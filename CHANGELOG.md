# 更新日志

本文件记录 BlueMate 的所有公开发布版本。每次发版前把改动写在 `[Unreleased]` 下，运行 `./scripts/release.sh <版本号>` 会把它固化为对应版本段落；GitHub Actions 会把该段落作为 Release 说明发布。

## [Unreleased]

## [1.0.0] - 2026-12-31

首个公开版本，面向 macOS 13 及以上，提供 Intel 与 Apple 芯片两个原生安装包。

### 新增

- 菜单栏设备管理：已连接 / 未连接分组，一键连接与断开，显示左右耳与充电盒电量，以及「音乐和通话」「音乐播放」「语音通话」能力标注
- 连接弹窗：居中卡片与顶部胶囊两种样式，可关闭；AirPods、AirPods Pro、AirPods Max、HUAWEI FreeClip 内置 61 帧开盖动画，FreeClip 2、FreeBuds Pro 5、Beats Studio Pro、Powerbeats Pro 2 使用静态产品图；多台设备依次排队显示 4 秒
- 播放能力提醒：音频设备缺少 A2DP 时提示「音乐可能无声，试试重新连接」
- 系统控制：重启蓝牙（结束卡死的 bluetoothd 并自动回连之前设备）、菜单栏蓝牙开关（关闭前确认）
- 接管系统蓝牙菜单栏图标：自绘蓝牙符文与系统图标同形同尺寸，可一键隐藏或恢复系统蓝牙图标
- 外观：跟随系统 / 浅色 / 深色，macOS 26 使用 Liquid Glass，旧系统回退原生材质
- 登录时自动启动（SMAppService）；点击菜单栏其他图标或屏幕任意位置自动收起面板
- 软件更新：设置页显示当前版本，从 GitHub Releases 检查新版本，按芯片自动下载安装包、替换应用并重启
- 右键设备可手动指定「连接弹窗配图」，按型号预览动画

### 发布

- GitHub Actions 在 `v*` 标签上分别于 Intel 与 Apple Silicon 构建原生安装包，并发布 GitHub Release
- GitHub Pages 产品主页：在线产品动画演示、按芯片下载与安装说明
