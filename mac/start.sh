#!/bin/sh
# 启动面板（前台）。launchd 通过本脚本启动并守护面板。
cd "$(dirname "$0")/.." || exit 1

if [ ! -x .venv/bin/python ]; then
  sh mac/setup.sh || exit 1
fi

export DASHBOARD_PORT="${DASHBOARD_PORT:-8766}"
if [ -z "$SCRAPER_PASSPHRASE" ] && [ -f mac/.passphrase ]; then
  SCRAPER_PASSPHRASE="$(cat mac/.passphrase)"
  export SCRAPER_PASSPHRASE
fi

if [ -n "$SCRAPER_PASSPHRASE" ]; then
  exec .venv/bin/python dashboard.py --no-prompt "$@"
else
  exec .venv/bin/python dashboard.py "$@"
fi
