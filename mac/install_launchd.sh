#!/bin/sh
# 一键安装并启动 24 小时运行（macOS LaunchAgent：面板守护 + 每 6 小时自动抓取 + 防休眠）
set -e
cd "$(dirname "$0")/.." || exit 1
APP_DIR="$(pwd -P)"
AGENTS="$HOME/Library/LaunchAgents"
DOMAIN="gui/$(id -u)"

if [ ! -x .venv/bin/python ]; then
  sh mac/setup.sh
fi

mkdir -p "$AGENTS" mac/logs

if [ ! -s mac/.passphrase ]; then
  printf '请输入密码库口令（输入时不显示）：'
  stty -echo 2>/dev/null || true
  PASS=""
  read -r PASS || true
  stty echo 2>/dev/null || true
  printf '\n'
  if [ -z "$PASS" ]; then
    echo "口令不能为空"
    exit 1
  fi
  printf '%s' "$PASS" > mac/.passphrase
  chmod 600 mac/.passphrase
fi

if ! SCRAPER_PASSPHRASE="$(cat mac/.passphrase)" .venv/bin/python -c "import secret_store; secret_store.unlock()" 2>/dev/null; then
  echo "密码库口令不正确。请删除 mac/.passphrase 后重试。"
  exit 1
fi

install_one() {
  NAME="$1"
  TEMPLATE="mac/${NAME}.plist.template"
  DEST="$AGENTS/${NAME}.plist"
  sed "s|__APP_DIR__|${APP_DIR}|g" "$TEMPLATE" > "$DEST"
  chmod 644 "$DEST"
  launchctl bootout "$DOMAIN/${NAME}" >/dev/null 2>&1 || true
  launchctl unload "$DEST" >/dev/null 2>&1 || true
  sleep 1
  launchctl bootstrap "$DOMAIN" "$DEST"
  launchctl enable "$DOMAIN/${NAME}" >/dev/null 2>&1 || true
}

for NAME in com.wandalink.dashboard com.wandalink.autoscrape com.wandalink.caffeinate; do
  install_one "$NAME"
done

sleep 4
if curl -fsS --max-time 5 "http://127.0.0.1:8766/api/stats" >/dev/null 2>&1; then
  echo "面板已启动：http://localhost:8766"
else
  echo "面板还在启动，稍等几秒后打开 http://localhost:8766"
  echo "若打不开，查看：$APP_DIR/mac/logs/launchd-dashboard.err.log"
fi
echo "已安装 24 小时任务："
echo "  - 面板守护：崩溃自动重启"
echo "  - 自动抓取：每 6 小时一轮（日志 mac/logs/autoscrape.log）"
echo "  - 防休眠：caffeinate 常驻"
echo "当前数据抓取可打开面板点击「开始抓取」，或运行 sh mac/autoscrape_tick.sh 立即触发一轮。"
