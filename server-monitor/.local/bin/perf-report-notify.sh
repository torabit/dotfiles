#!/usr/bin/env bash
# perf-report.sh の出力を Slack incoming webhook へ流す。perf-report.timer から呼ばれる。
#
#   hermes cron から lura の systemd timer に移したのは、hermes の cron scheduler が
#   gateway プロセス内で動くため、Socket Mode が沈黙死すると日次レポートも一緒に止まるから。
#   配信も hermes send ではなく webhook にして、hermes のインストール自体から独立させている。
#
#   検証用:
#     PERF_REPORT_DRY_RUN=1 perf-report-notify.sh   # 送らずに本文を stdout に出す
#     PERF_DAY_OFFSET=2 perf-report-notify.sh       # 2 日前を対象にする（perf-report.sh に渡る）
set -euo pipefail

REPORT="${PERF_REPORT_BIN:-$HOME/.local/bin/perf-report.sh}"
ENV_FILE="${PERF_REPORT_ENV:-${XDG_CONFIG_HOME:-$HOME/.config}/perf-report/env}"

if [ -r "$ENV_FILE" ]; then
  set -a
  # shellcheck disable=SC1090
  . "$ENV_FILE"
  set +a
fi

# 本文を Slack に送る。dry-run のときは stdout に出すだけで送らない。
post() {
  local text="$1" payload resp code
  if [ -n "${PERF_REPORT_DRY_RUN:-}" ]; then
    printf '%s\n' "$text"
    return 0
  fi
  payload=$(jq -n --arg t "$text" '{text: $t}')
  resp=$(curl -sS -X POST -H 'Content-Type: application/json' --data "$payload" \
    --max-time 20 --retry 3 --retry-delay 10 --retry-connrefused \
    -w '\n%{http_code}' "$SLACK_WEBHOOK_URL")
  code="${resp##*$'\n'}"
  if [ "$code" != "200" ]; then
    echo "Slack への POST が失敗した (HTTP $code): ${resp%$'\n'*}" >&2
    return 1
  fi
}

if [ -z "${SLACK_WEBHOOK_URL:-}" ] && [ -z "${PERF_REPORT_DRY_RUN:-}" ]; then
  echo "SLACK_WEBHOOK_URL が未設定。$ENV_FILE に設定する必要がある。" >&2
  exit 1
fi

# レポート本体。stderr は握って通知に載せる。journal だけに落とすと壊れたことに気づけない。
err_file=$(mktemp)
trap 'rm -f "$err_file"' EXIT
# `if ! body=$(...)` だと $? が否定後の 0 になるので、代入と判定を分ける。
set +e
body=$(bash "$REPORT" 2>"$err_file")
rc=$?
set -e
if [ "$rc" -ne 0 ]; then
  post "$(printf '⚠ *日次パフォーマンスレポートの生成に失敗した* (exit %d)\n```\n%s\n```' \
    "$rc" "$(tail -c 2000 "$err_file")")" || true
  exit "$rc"
fi

# perf-report.sh が空を返すことは今は無いが、空 = 通知なしの規約は残しておく。
[ -n "$body" ] || exit 0

post "$body"
