#!/usr/bin/env bash
# サーバーの異常を調べ、前回から状態が変わったときだけ Slack へ送る。health-check.timer から呼ばれる。
#
#   検証用:
#     HEALTH_DRY_RUN=1 health-check.sh       # 送らずに本文を stdout に出す
#     HEALTH_STATE_DIR=<dir>                 # 本番の状態を汚さずに試す
#     HEALTH_THR_DISK=20                     # ディスク使用率のしきい値 (%)
set -euo pipefail

ENV_FILE="${HEALTH_ENV:-$HOME/.config/perf-report/env}"
STATE_DIR="${HEALTH_STATE_DIR:-$HOME/.local/state/health-check}"
THR_DISK="${HEALTH_THR_DISK:-85}"
REBOOT_DAYS="${HEALTH_REBOOT_DAYS:-7}"
SMART_ALERT="${HEALTH_SMART_ALERT:-/var/lib/smart-alert/alert}"
REBOOT_FLAG="${HEALTH_REBOOT_FLAG:-/var/run/reboot-required}"
MOUNTS=(/ /home /boot)
CONTAINERS=(obsidian-couchdb telele-db-1)

mkdir -p "$STATE_DIR"
prev="$STATE_DIR/problems.tsv"
reboot_since="$STATE_DIR/reboot-since"
touch "$prev"
cur=$(mktemp "$STATE_DIR/.problems.XXXXXX")
trap 'rm -f "$cur"' EXIT

add() { printf '%s\t%s\n' "$1" "$2" >>"$cur"; }
has_key() { cut -f1 "$2" | grep -Fxq -- "$1"; }

# 確認コマンド自体の失敗も異常として送る。journal に落ちるだけだと気づけない。
check_units() {
  local scope="$1" out unit
  if ! out=$(systemctl "--$scope" list-units --failed --no-legend --plain 2>&1); then
    add "check:$scope" "systemd ($scope) の状態を取得できない"
    return
  fi
  while read -r unit _; do
    # 自分自身の過去の失敗は、いま動いている時点で解消している。
    if [ -n "$unit" ] && [ "$unit" != health-check.service ]; then
      add "unit:$scope:$unit" "systemd ($scope) の $unit が失敗している"
    fi
  done <<<"$out"
}

check_disk() {
  local mount used thr
  for mount in "${MOUNTS[@]}"; do
    if ! used=$(df --output=pcent "$mount" 2>/dev/null | tail -1 | tr -dc '0-9') || [ -z "$used" ]; then
      add "check:disk:$mount" "$mount の使用率を取得できない"
      continue
    fi
    # しきい値の前後で異常と復旧を繰り返さないよう、復旧は 2 ポイント下で判定する。
    thr=$THR_DISK
    if has_key "disk:$mount" "$prev"; then thr=$((THR_DISK - 2)); fi
    if [ "$used" -ge "$thr" ]; then add "disk:$mount" "$mount の使用率が ${used}%"; fi
  done
}

check_docker() {
  local name out
  if ! docker info >/dev/null 2>&1; then
    add "check:docker" "Docker に接続できない"
    return
  fi
  for name in "${CONTAINERS[@]}"; do
    if ! out=$(docker inspect -f '{{.State.Status}} {{if .State.Health}}{{.State.Health.Status}}{{end}}' "$name" 2>/dev/null); then
      add "docker:$name" "コンテナ $name が無い"
    elif [[ "$out" != running* ]] || [[ "$out" == *unhealthy* ]]; then
      add "docker:$name" "コンテナ $name の状態が $out"
    fi
  done
}

check_reboot() {
  if [ ! -e "$REBOOT_FLAG" ]; then
    rm -f "$reboot_since"
    return
  fi
  # フラグの mtime は更新のたびに新しくなりうるので、最初に見た時刻を持っておく。
  [ -s "$reboot_since" ] || stat -c %Y "$REBOOT_FLAG" >"$reboot_since"
  local days=$((($(date +%s) - $(<"$reboot_since")) / 86400))
  if [ "$days" -ge "$REBOOT_DAYS" ]; then add "reboot" "再起動待ちが ${days} 日続いている"; fi
}

check_smart() {
  if [ -s "$SMART_ALERT" ]; then
    add "smart" "SMART の異常: $(tail -n 1 "$SMART_ALERT" | tr '\t' ' ' | cut -c1-300)"
  fi
}

post() {
  if [ -n "${HEALTH_DRY_RUN:-}" ]; then
    printf '%s\n' "$1"
    return 0
  fi
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  jq -n --arg t "$1" '{text: $t}' |
    curl -fsS -o /dev/null -X POST -H 'Content-Type: application/json' --data @- \
      --max-time 20 --retry 3 --retry-delay 10 --retry-connrefused "${SLACK_WEBHOOK_URL:?}"
}

check_units system
check_units user
check_disk
check_docker
check_reboot
check_smart

body=""
while IFS=$'\t' read -r key msg; do
  if ! has_key "$key" "$prev"; then body+="⚠ $msg"$'\n'; fi
done <"$cur"
while IFS=$'\t' read -r key msg; do
  if ! has_key "$key" "$cur"; then body+="✅ 復旧: $msg"$'\n'; fi
done <"$prev"

# 送信に失敗したら状態を更新せずに終わり、次回に送り直す。
if [ -n "$body" ]; then post "*$(hostname) の状態変化*"$'\n'"${body%$'\n'}"; fi
mv "$cur" "$prev"
