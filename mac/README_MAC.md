# Mac mini 24 小时运行说明

本目录的脚本让面板和抓取任务在 Mac mini 上开机自启、崩溃自动重启、每 6 小时自动抓取一轮，并阻止空闲休眠。

## 一次性安装

在「终端」执行：

```sh
cd ~/wandalink-scraper-macmini/facebook-group-scraper   # 换成你实际解压的路径
sh mac/setup.sh            # 创建 .venv、安装依赖和 Playwright Chromium（需联网）
sh mac/install_launchd.sh  # 输入一次密码库口令，安装并启动 3 个后台任务
```

`install_launchd.sh` 会：

1. 把口令保存到 `mac/.passphrase`（权限 600，仅当前用户可读），用于自动解锁加密登录会话；
2. 在 `~/Library/LaunchAgents/` 生成并加载：
   - `com.wandalink.dashboard`：常驻面板（端口 8766），崩溃自动重启；
   - `com.wandalink.autoscrape`：每 6 小时（21600 秒）触发一轮抓取；
   - `com.wandalink.caffeinate`：阻止空闲休眠。

安装完成后浏览器打开：**http://localhost:8766**

## 首次可能需要重新登录 Facebook

`data/vault.enc` 里保存的登录会话是 2026-10-26 的，可能已过期。若面板提示未登录、登录检查点或抓取时跳到登录页：

1. 打开面板「账号 / Account」页；
2. 重新登录 Facebook（或粘贴浏览器 cookies）；
3. 已确认的检查点警告可在面板关闭；之后自动任务会继续。

## 日常查看

- 面板：http://localhost:8766
- 自动抓取日志：`mac/logs/autoscrape.log`
- 面板守护日志：`mac/logs/launchd-dashboard.err.log`、`mac/logs/launchd-dashboard.out.log`
- 抓取详细日志：`data/logs.txt`

## 常用命令

```sh
# 查看后台任务状态
launchctl print gui/$(id -u)/com.wandalink.dashboard | head -20
launchctl print gui/$(id -u)/com.wandalink.autoscrape | head -20

# 立即触发一轮抓取（等同于每 6 小时的自动触发）
sh mac/autoscrape_tick.sh

# 重启面板
launchctl kickstart -k gui/$(id -u)/com.wandalink.dashboard

# 修改自动抓取间隔（默认 6 小时 = 21600 秒，建议 4-8 小时）
launchctl bootout gui/$(id -u)/com.wandalink.autoscrape
sed -i '' 's|<integer>21600</integer>|<integer>14400</integer>|' ~/Library/LaunchAgents/com.wandalink.autoscrape.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.wandalink.autoscrape.plist

# 停止并移除全部 24 小时任务（数据不动）
sh mac/uninstall_launchd.sh
```

## 让 Mac mini 真正 24 小时在线

- **系统设置 → 用户与群组 → 自动登录**：打开并选择当前用户。LaunchAgent 在用户登录后才会启动；重启后自动登录可保证无人值守恢复。
- **系统设置 → 锁定屏幕 / 节能**：关闭「显示器关闭时自动进入睡眠」（脚本里的 `caffeinate` 也会阻止空闲休眠，但合盖/断电不适用；Mac mini 无合盖问题）。
- 也可在终端执行：`sudo pmset -a sleep 0 disksleep 0`（需要管理员密码）。

## 可选：从局域网其它电脑打开面板

默认只监听本机 `127.0.0.1`。如果要从同一 Wi-Fi 下的电脑/手机访问：

1. 编辑 `~/Library/LaunchAgents/com.wandalink.dashboard.plist`，把 `DASHBOARD_HOST` 的值从 `127.0.0.1` 改为 `0.0.0.0`；
2. 重启面板：`launchctl kickstart -k gui/$(id -u)/com.wandalink.dashboard`；
3. 访问 `http://<Mac mini 的局域网 IP>:8766`。

注意：面板没有登录密码保护，只在可信的家庭/办公室局域网内这样用。

## 故障排查

| 现象 | 处理 |
|---|---|
| 打不开 `localhost:8766` | 看 `mac/logs/launchd-dashboard.err.log`；确认端口没被其它程序占用：`lsof -i :8766` |
| `setup.sh` 报没有 python3 | 安装 Python 3.10+：`xcode-select --install` 或从 python.org 下载安装包，然后重跑 `sh mac/setup.sh` |
| Chromium 无法启动 | 重跑 `.venv/bin/python -m playwright install chromium`；或安装 Google Chrome（程序会自动回退到 Chrome） |
| 自动抓取没有运行 | 看 `mac/logs/autoscrape.log`；若显示 `密码库已锁定`，重新执行 `sh mac/install_launchd.sh` 更新口令；若显示 `checkpoint pending`，打开面板确认检查点 |
| 提示口令错误 | `rm mac/.passphrase` 后重新运行 `sh mac/install_launchd.sh` |
| 修改了 `.env` 想生效 | `launchctl kickstart -k gui/$(id -u)/com.wandalink.dashboard` 重启面板 |

## 包内 `.env` 的改动说明

为了让 Mac mini 无显示器也能稳定运行，打包副本的 `.env` 里 `HEADLESS=true`（无界面运行 Chromium），并保持 `DASHBOARD_PORT=8766`、原 `HASH_SALT`（保证已抓数据的作者哈希、帖子 key 与原来一致）。其余设置沿用 `data/settings.json`（低风险模式、自动回复、5 个群组等）。
