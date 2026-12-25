#!/usr/bin/env bash
# ai-x1-pro の前日 24h 分の稼働メトリクスを要約する日次レポート。
#   LLM を通さない決定論的スクリプト。レポート本文を stdout に出すだけで配信はしない。
#   配信は perf-report-notify.sh（Slack incoming webhook）が担い、
#   起動は lura の perf-report.timer が担う。hermes の cron からは 2026-08-20 に外した。
#   データ源は sysstat が /var/log/sysstat/sa<DD> に溜めた実測値。合成負荷はかけない。
#
#   使い方:
#     bash perf-report.sh                 # 前日分をレポート
#     PERF_DAY_OFFSET=2 bash perf-report.sh   # 2 日前をレポート（検証用）
#     PERF_THR_DISK=1 bash perf-report.sh     # 閾値を下げて警告表示を検証
set -euo pipefail
export LC_ALL=C S_TIME_FORMAT=ISO

# ── 設定 ────────────────────────────────────────────────────────────────
DAY_OFFSET="${PERF_DAY_OFFSET:-1}"          # 何日前を対象にするか
SA_DIR=/var/log/sysstat
HIST="${PERF_HISTORY:-${XDG_STATE_HOME:-$HOME/.local/state}/perf-report/perf-history.tsv}"
SAMPLE_INTERVAL=600                          # sysstat-collect.timer の間隔（秒）
EXPECTED_SAMPLES=$(( 86400 / SAMPLE_INTERVAL ))

# 閾値。超えた行の先頭に警告マークを付ける。
THR_DISK="${PERF_THR_DISK:-85}"              # %
THR_TEMP="${PERF_THR_TEMP:-95}"              # ℃
THR_IOWAIT="${PERF_THR_IOWAIT:-10}"          # %
THR_MEM="${PERF_THR_MEM:-90}"                # %
WARN='⚠'

# ── 対象日の sar ファイルを特定する ────────────────────────────────────
target_date=$(date -d "$DAY_OFFSET days ago" +%Y-%m-%d)
prev_date=$(date -d "$((DAY_OFFSET + 1)) days ago" +%Y-%m-%d)
SA="$SA_DIR/sa$(date -d "$DAY_OFFSET days ago" +%d)"

if [ ! -r "$SA" ]; then
  echo "$WARN 日次レポート: $SA が読めません（sysstat の収集が止まっている可能性）"
  exit 0
fi

# sa<DD> は日付だけのローテーションなので、中身が本当に対象日かを検証する。
# 収集が止まっていれば古い月の同日ファイルを掴んでしまう。
file_date=$(sar -u -f "$SA" 2>/dev/null | head -1 | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' || true)
if [ "$file_date" != "$target_date" ]; then
  echo "$WARN 日次レポート: $SA の日付が ${file_date:-不明} で、期待した $target_date と一致しません。sysstat の収集を確認してください。"
  exit 0
fi

# ── sar の列から平均と極値を取り出す ──────────────────────────────────
# 引数: <sar オプション> <列番号> <max|min>
# 出力: "<Average 行の値> <極値> <極値の時刻>"
sar_col() {
  local opts="$1" col="$2" mode="$3"
  # shellcheck disable=SC2086  # opts は意図的に単語分割させる
  # 平均は sar の Average 行を使わず自前で出す。sysstat を再起動した日は
  # activity セットごとに区切られて Average 行が複数出るため、Average を拾うと
  # 最後の区間だけの平均になってしまう。
  sar $opts -f "$SA" | awk -v c="$col" -v mode="$mode" '
    $1 !~ /^[0-9][0-9]:[0-9][0-9]:[0-9][0-9]$/ { next }   # 見出しと Average 行を落とす
    $(c) !~ /^-?[0-9]+\.?[0-9]*$/ { next }                # 列見出しと LINUX RESTART を落とす
    {
      v = $(c) + 0
      sum += v
      n++
      if (!seen)                        { ex = v; et = $1; seen = 1 }
      else if (mode == "max" && v > ex) { ex = v; et = $1 }
      else if (mode == "min" && v < ex) { ex = v; et = $1 }
    }
    END {
      if (!seen) { print "0 0 -- 0" }
      else       { printf "%.2f %s %s %d\n", sum / n, ex, et, n }
    }'
}

# CPU: %idle から busy を導く（%user + %nice + %system + %iowait + %steal の和と等価）
# sar -u の列は 1:時刻 2:all 3:%user 4:%nice 5:%system 6:%iowait 7:%steal 8:%idle
read -r idle_avg idle_min idle_min_t samples <<<"$(sar_col "-u" 8 min)"
cpu_avg=$(awk -v v="$idle_avg" 'BEGIN{printf "%.1f", 100 - v}')
cpu_peak=$(awk -v v="$idle_min" 'BEGIN{printf "%.1f", 100 - v}')
cpu_peak_t=${idle_min_t%:*}   # 秒を落として HH:MM にする

read -r iowait_avg iowait_peak iowait_peak_t _ <<<"$(sar_col "-u" 6 max)"
iowait_peak_t=${iowait_peak_t%:*}

read -r load_avg load_peak load_peak_t _ <<<"$(sar_col "-q" 4 max)"
load_peak_t=${load_peak_t%:*}

# メモリ: %memused は buffer/cache を含んで実感と合わないので、
# MemTotal - kbavail を「実質使用量」として扱う。kbavail の最小がピーク。
mem_total_kb=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
read -r avail_avg avail_min avail_min_t _ <<<"$(sar_col "-r" 3 min)"
mem_avg_gb=$(awk -v t="$mem_total_kb" -v a="$avail_avg" 'BEGIN{printf "%.1f", (t-a)/1048576}')
mem_peak_gb=$(awk -v t="$mem_total_kb" -v a="$avail_min" 'BEGIN{printf "%.1f", (t-a)/1048576}')
mem_total_gb=$(awk -v t="$mem_total_kb" 'BEGIN{printf "%.1f", t/1048576}')
mem_peak_pct=$(awk -v t="$mem_total_kb" -v a="$avail_min" 'BEGIN{printf "%.1f", (t-a)/t*100}')
mem_peak_t=${avail_min_t%:*}

# I/O: bread/s と bwrtn/s は 512B セクタ/秒。discard(bdscd/s) は TRIM なので数えない。
read -r bread_avg _ _ _ <<<"$(sar_col "-b" 6 max)"
read -r bwrtn_avg _ _ _ <<<"$(sar_col "-b" 7 max)"
io_read_gb=$(awk -v r="$bread_avg" 'BEGIN{printf "%.1f", r*512*86400/1e9}')
io_write_gb=$(awk -v r="$bwrtn_avg" 'BEGIN{printf "%.1f", r*512*86400/1e9}')

# ── 温度 ────────────────────────────────────────────────────────────────
# hwmon の name が $1 のチップから temp*_input の最大値を℃で返す
hw() {
  local want="$1" mx=0 v
  for d in /sys/class/hwmon/hwmon*; do
    [ -r "$d/name" ] || continue
    [ "$(cat "$d/name")" = "$want" ] || continue
    for f in "$d"/temp*_input; do
      [ -r "$f" ] || continue
      v=$(cat "$f")
      [ "$v" -gt "$mx" ] && mx=$v
    done
  done
  awk -v v="$mx" 'BEGIN{printf "%.1f", v/1000}'
}

# sysstat が POWER 統計を収集していれば日次の最大値が取れる。ただし sar の TEMP は
# device 名が temp1..N でどのチップか判別できないので「全センサーの日次最大」として扱う。
# チップ別の内訳は hwmon の実行時点値で補う。POWER を有効化した当日は当日分の
# レコードが存在しないため、件数 0 なら日次最大は出さない。
temp_daily_max=""
if sar -m TEMP -f "$SA" >/dev/null 2>&1; then
  temp_daily_max=$(sar -m TEMP -f "$SA" | awk '
    $1 ~ /^[0-9][0-9]:[0-9][0-9]:[0-9][0-9]$/ && $3 ~ /^-?[0-9]+\.?[0-9]*$/ {
      n++
      if ($3 + 0 > mx) mx = $3 + 0
    }
    END { if (n) printf "%.1f", mx }')
fi
temp_cpu_now=$(hw k10temp)
temp_now="cpu ${temp_cpu_now}C nvme $(hw nvme)C igpu $(hw amdgpu)C dram $(hw spd5118)C"
# 閾値判定は日次最大があればそれを、無ければ CPU の実行時点値で行う
temp_judge="${temp_daily_max:-$temp_cpu_now}"
temp_max_disp="${temp_daily_max:+${temp_daily_max}C}"
temp_max_disp="${temp_max_disp:--}"

# ── ディスク ────────────────────────────────────────────────────────────
# 出力: "<使用率%> <使用量GB>"
disk_of() {
  df -B1 --output=pcent,used "$1" | awk 'NR==2{gsub(/%/,"",$1); printf "%d %.1f", $1, $2/1e9}'
}
read -r root_pct root_gb <<<"$(disk_of /)"
read -r home_pct home_gb <<<"$(disk_of /home)"

# ── 履歴を更新する（同じ日付の行は差し替えるので再実行しても重複しない） ──
mkdir -p "$(dirname "$HIST")"
if [ ! -e "$HIST" ]; then
  printf 'date\tcpu_avg\tcpu_peak\tiowait_avg\tload_avg\tload_peak\tmem_avg_gb\tmem_peak_gb\tio_read_gb\tio_write_gb\ttemp_max\troot_pct\troot_gb\thome_pct\thome_gb\n' > "$HIST"
fi

# 前日比はディスク使用量の増減を見る。履歴に前日行が無ければ表示しない。
delta_of() {  # 引数: 履歴の列番号
  awk -F'\t' -v d="$prev_date" -v c="$1" -v now="$2" '
    $1 == d { printf " (前日比 %+.1fGB)", now - $(c); found = 1 }
    END { if (!found) printf "" }' "$HIST"
}
root_delta=$(delta_of 13 "$root_gb")
home_delta=$(delta_of 15 "$home_gb")

tmp_hist=$(mktemp)
awk -F'\t' -v d="$target_date" 'NR == 1 || $1 != d' "$HIST" > "$tmp_hist"
printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
  "$target_date" "$cpu_avg" "$cpu_peak" "$iowait_avg" "$load_avg" "$load_peak" \
  "$mem_avg_gb" "$mem_peak_gb" "$io_read_gb" "$io_write_gb" "$temp_judge" \
  "$root_pct" "$root_gb" "$home_pct" "$home_gb" >> "$tmp_hist"
# 日付順に整列させる（ヘッダは先頭に固定）
{ head -1 "$tmp_hist"; tail -n +2 "$tmp_hist" | sort -t "$(printf '\t')" -k1,1; } > "$HIST"
rm -f "$tmp_hist"

# ── 閾値判定 ────────────────────────────────────────────────────────────
mark() {  # 引数: 実測値 閾値 → 超過なら警告マーク、そうでなければ空白
  awk -v v="$1" -v t="$2" -v w="$WARN" 'BEGIN{ printf "%s", (v+0 > t+0 ? w : " ") }'
}
m_iowait=$(mark "$iowait_peak" "$THR_IOWAIT")
m_mem=$(mark "$mem_peak_pct" "$THR_MEM")
m_temp=$(mark "$temp_judge" "$THR_TEMP")
m_root=$(mark "$root_pct" "$THR_DISK")
m_home=$(mark "$home_pct" "$THR_DISK")

# ── 出力 ────────────────────────────────────────────────────────────────
weekday=$(date -d "$target_date" +%a)
printf '*%s 日次レポート* %s (%s)\n' "$(hostname)" "$target_date" "$weekday"
printf '```\n'
printf '  CPU     avg %5s%%  peak %5s%% (%s)\n' "$cpu_avg" "$cpu_peak" "$cpu_peak_t"
printf '%s IOWAIT  avg %5s%%  peak %5s%% (%s)\n' "$m_iowait" "$iowait_avg" "$iowait_peak" "$iowait_peak_t"
printf '  LOAD    avg %5s   peak %5s  (%s)\n' "$load_avg" "$load_peak" "$load_peak_t"
printf '%s MEM     avg %5sGB peak %5sGB / %sGB (%s%%, %s)\n' \
  "$m_mem" "$mem_avg_gb" "$mem_peak_gb" "$mem_total_gb" "$mem_peak_pct" "$mem_peak_t"
printf '  IO      read %sGB  write %sGB\n' "$io_read_gb" "$io_write_gb"
printf '%s TEMP    日次max %-7s実行時点 %s\n' "$m_temp" "$temp_max_disp" "$temp_now"
printf '%s DISK    /      %3s%% %6sGB%s (実行時点)\n' "$m_root" "$root_pct" "$root_gb" "$root_delta"
printf '%s         /home  %3s%% %6sGB%s\n' "$m_home" "$home_pct" "$home_gb" "$home_delta"
printf '```\n'

if [ "$samples" -lt "$EXPECTED_SAMPLES" ]; then
  printf '_サンプル %d/%d — 収集の欠損があるため I/O 総量は実際より小さく出ている_\n' \
    "$samples" "$EXPECTED_SAMPLES"
fi
