#!/bin/sh
# 由 launchd 定时调用：触发一轮抓取。已有任务在运行时面板会拒绝，安全。
cd "$(dirname "$0")/.." || exit 1

PORT="${DASHBOARD_PORT:-8766}"
mkdir -p mac/logs
LOG="mac/logs/autoscrape.log"
STAMP="$(date '+%Y-%m-%d %H:%M:%S')"

# 登录检查点未确认时暂停自动抓取，避免反复撞检查点
if [ -f data/checkpoint.json ] && ! grep -qE '"acknowledged"[[:space:]]*:[[:space:]]*true' data/checkpoint.json; then
  echo "$STAMP skip: checkpoint pending (open dashboard to review)" >> "$LOG"
  exit 0
fi

# 手动停止标记存在时跳过
if [ -f data/stop.flag ]; then
  echo "$STAMP skip: stop.flag present" >> "$LOG"
  exit 0
fi

RESP="$(curl -sS --max-time 20 -X POST -H 'Content-Type: application/json' -d '{}' \
  "http://127.0.0.1:${PORT}/api/run" 2>&1)"
echo "$STAMP $RESP" >> "$LOG"
