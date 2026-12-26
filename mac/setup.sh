#!/bin/sh
# 首次安装：创建 .venv、安装 Python 依赖和 Playwright Chromium（macOS / Linux）
set -e
cd "$(dirname "$0")/.." || exit 1

PYTHON="${PYTHON:-python3}"
if ! command -v "$PYTHON" >/dev/null 2>&1; then
  echo "未找到 python3。请先安装 Python 3.10 或更新版本："
  echo "  官方安装包：https://www.python.org/downloads/macos/"
  echo "  或终端运行：xcode-select --install"
  exit 1
fi

if [ ! -x .venv/bin/python ]; then
  echo "==> 创建虚拟环境 .venv"
  "$PYTHON" -m venv .venv
fi

echo "==> 安装 Python 依赖"
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt

echo "==> 下载 Playwright Chromium"
.venv/bin/python -m playwright install chromium

chmod +x mac/*.sh start.sh 2>/dev/null || true
mkdir -p mac/logs
echo "==> 安装完成。下一步：sh mac/install_launchd.sh"
