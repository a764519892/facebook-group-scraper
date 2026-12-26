#!/bin/sh
# 停止并移除 24 小时任务（数据和密码库不动）
DOMAIN="gui/$(id -u)"
for NAME in com.wandalink.dashboard com.wandalink.autoscrape com.wandalink.caffeinate; do
  launchctl bootout "$DOMAIN/${NAME}" >/dev/null 2>&1 || true
  rm -f "$HOME/Library/LaunchAgents/${NAME}.plist"
done
echo "已停止并移除 24 小时任务。"
