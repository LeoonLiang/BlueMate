# BlueMate · 蓝牙管家

原生 macOS 菜单栏蓝牙管理工具：一键连接与断开设备，设备连上时弹出 61 帧开盖动画与电量卡片，还能重启蓝牙、接管系统蓝牙图标。默认内置 AirPods 系列素材，更多耳机素材从远端清单按需下载。界面零第三方框架依赖（SwiftUI + AppKit），内置 blueutil，安装后即可使用，完全免费开源。

[![Star](https://img.shields.io/github/stars/LeoonLiang/BlueMate?style=for-the-badge&logo=github&label=Star&color=0a0a0a)](https://github.com/LeoonLiang/BlueMate/stargazers)
[![Release](https://img.shields.io/github/v/release/LeoonLiang/BlueMate?style=for-the-badge&color=0a0a0a)](https://github.com/LeoonLiang/BlueMate/releases/latest)
[![License](https://img.shields.io/github/license/LeoonLiang/BlueMate?style=for-the-badge&color=0a0a0a)](LICENSE)
[![Platform](https://img.shields.io/badge/macOS-13%2B-0a0a0a?style=for-the-badge&logo=apple&logoColor=white)](https://leoonliang.github.io/BlueMate/)

**[官网与在线动画演示](https://leoonliang.github.io/BlueMate/)** · [下载 Apple 芯片版](https://github.com/LeoonLiang/BlueMate/releases/latest/download/BlueMate-Apple-Silicon.dmg) · [下载 Intel 版](https://github.com/LeoonLiang/BlueMate/releases/latest/download/BlueMate-Intel.dmg) · [更新日志](CHANGELOG.md) · [欢迎 PR 产品动画](#欢迎-pr-更多产品动画)

[![在 GitHub 点个 Star](https://img.shields.io/badge/GitHub-Star%20BlueMate-0a0a0a?style=for-the-badge&logo=github)](https://github.com/LeoonLiang/BlueMate/stargazers)

![BlueMate 蓝牙管家](site/assets/og.png)

## 截图

| 浅色 | 深色 |
| --- | --- |
| ![设备列表 · 浅色](site/assets/screenshots/devices-light.png) | ![设备列表 · 深色](site/assets/screenshots/devices-dark.png) |
| ![设置 · 浅色](site/assets/screenshots/settings-light.png) | ![设置 · 深色](site/assets/screenshots/settings-dark.png) |

## 下载与安装

| 芯片 | 安装包 | 适用机型 |
| --- | --- | --- |
| Apple Silicon | [BlueMate-Apple-Silicon.dmg](https://github.com/LeoonLiang/BlueMate/releases/latest/download/BlueMate-Apple-Silicon.dmg) | M1 / M2 / M3 / M4 系列 Mac |
| Intel | [BlueMate-Intel.dmg](https://github.com/LeoonLiang/BlueMate/releases/latest/download/BlueMate-Intel.dmg) | x86_64 架构的旧款 Mac |

1. 打开下载好的 DMG，将 `BlueMate.app` 拖入「应用程序」文件夹。
2. 首次打开若提示「未验证开发者」或「Apple 无法检查是否包含恶意软件」：点「完成」，打开 **系统设置 → 隐私与安全性**，在底部「安全性」处点「仍要打开」，输入密码后再确认一次。macOS 13 / 14 也可以右键点按 BlueMate 选择「打开」；或在终端执行 `xattr -dr com.apple.quarantine /Applications/BlueMate.app`。
3. 在 BlueMate 设置里打开「登录时自动启动」。若 macOS 要求批准，点击「前往系统设置…」并允许 BlueMate。
4. 之后的版本在「设置 → 软件更新」一键检查并自动安装（应用内更新直接原地替换应用，无需重新下载 DMG）。Release 中同时附带 zip 包供应用内更新与手动下载使用。

## 功能

- **设备管理**：列出所有已配对设备，按连接状态分组；一键连接 / 断开；音频设备按系统提供的信息显示「音乐和通话」「音乐播放」或「语音通话」；右键复制地址、指定连接弹窗配图
- **即装即用**：连接、断开与蓝牙开关由随应用内置的 [blueutil](https://github.com/toy/blueutil) 完成，无需另行安装任何命令行工具
- **连接弹窗**：居中卡片或右上角胶囊（屏幕右上角），显示电量（左耳、右耳、充电盒）与 61 帧开盖动画，持续 4 秒，多台设备依次排队；设置里可按已下载的素材「预览」
- **重复连接提醒**：默认「短时重连不重复」——同一设备 5 分钟内重连只更新列表与电量，不重复弹窗；可切换「总是提醒」；手动点击「连接」始终弹出提醒；鼠标悬停在问号上可查看规则
- **播放提醒**：已连接的音频设备有服务信息但缺少立体声播放协议时，提示「音乐可能无声，试试重新连接」。系统未返回服务信息时只显示设备类型
- **重启蓝牙**：一键结束卡死的 `bluetoothd`（系统密码弹窗授权），等待系统拉起后自动重连之前的设备，专治「连上耳机没声音」
- **蓝牙开关**：菜单栏直接开关蓝牙（关闭前确认）；断开键盘、鼠标等输入设备前同样二次确认
- **接管系统蓝牙图标位**：
  - 菜单栏图标为自绘蓝牙符文模板图（8.5×14.5pt，与系统蓝牙图标同形同尺寸）
  - 设置页「系统蓝牙菜单栏图标」开关一键隐藏 / 恢复**系统**蓝牙菜单栏图标：`defaults -currentHost write com.apple.controlcenter Bluetooth -int 8`（8 = 仅控制中心，18 = 菜单栏 + 控制中心），实时生效
  - 应用首次启动会在自身偏好里写入 `NSStatusItem Preferred Position BlueMate = 269`（对应系统蓝牙原来的槽位，WiFi 左侧）
- **外观**：默认跟随系统，可固定浅色或深色；macOS 26 使用 Liquid Glass，旧系统使用原生材质。构建需要 Xcode 26 或更高版本
- **软件更新与素材库**：设置页分别提供「软件更新」与「素材库」两个弹窗入口。软件更新弹窗查看更新内容并下载更新应用；素材库弹窗列出远端素材清单，按需下载、更新或删除耳机配图。默认内置 AirPods、AirPods Pro、AirPods Max 素材，其余素材维护在远端，更新远端清单即可生效，无需发版
- **关于**：设置页底部显示版本、作者 LeoonLiang 以及 GitHub 仓库与官网链接
- **弹窗自动收起**：点击菜单栏其他图标（Wi-Fi 等）或屏幕任意位置时，通过全局鼠标事件监听自动关闭面板

### 外观和连接提醒

连接弹窗默认使用居中卡片，可切换为右上角胶囊或关闭。点击「预览」可以按已下载的素材查看带示例电量的动画。设备列表中右键选择「连接弹窗配图」可以为改名的耳机手动指定型号（只列出已下载的素材），选择「自动识别」恢复按名称匹配。未匹配或素材已删除的设备使用系统符号。实际连接时只显示系统提供的电量，支持左右耳和充电盒。首次成功扫描只建立设备列表。

「重复连接提醒」默认选「短时重连不重复」：同一设备 5 分钟内再次连接时，只更新设备列表与电量，不重复弹窗；切换到「总是提醒」则每次连上都会弹出；手动点击「连接」始终会弹出提醒。鼠标悬停在设置项旁边的问号上会显示这条规则的提示。

开启提醒时，应用使用 IOBluetooth 监听连接事件，可能在启动时请求蓝牙权限。菜单面板关闭时每 45 秒补查一次，关闭提醒后停止后台监听和定期补查。面板打开时每 6 秒刷新。若系统未上报事件，提醒可能延迟，短暂连接可能漏报。打开系统「减弱动态效果」后使用静态展示。

### 蓝牙权限（TCC）

蓝牙管家通过内置的 blueutil 访问蓝牙，需要 Info.plist 里的 `NSBluetoothAlwaysUsageDescription`；首次监听或控制设备时可能弹出系统授权「BlueMate.app 想要使用蓝牙」，点**允许**即可（之后静默）。

本项目为 ad-hoc 签名，每次安装或更新都会改变 cdhash，TCC 授权会失效，下次操作需再点一次允许（或到 系统设置 → 隐私与安全性 → 蓝牙 手动开启）。

## 软件更新与素材库

设置页分别提供「软件更新」和「素材库」两个入口，各自打开独立弹窗：

- **软件更新**（点击「检查更新…」打开）：打开即请求 `https://api.github.com/repos/LeoonLiang/BlueMate/releases/latest`，按数字比较三段版本号，只有远端更新时才提示「发现新版本」，并展示 Release 的更新内容；点击「下载并更新」后按当前芯片选择安装包（Apple Silicon 取 `BlueMate-Apple-Silicon.zip`，Intel 取 `BlueMate-Intel.zip`），下载安装包并按 Release 提供的 SHA-256 摘要校验，`ditto` 解压并校验 `Info.plist` 版本号与应用标识，再原子替换当前 `.app` 并重启应用；失败会保留旧版本并显示原因
- **素材库**（点击「管理素材…」打开）：列出远端素材清单 `https://leoonliang.github.io/BlueMate/artworks/manifest.json` 中的产品，显示「61 帧动画」或「静态配图」与大小，可按需「下载」「更新」或「删除」。应用默认内置 AirPods、AirPods Pro、AirPods Max 三款 WebP 序列，也可以删除；其余素材（HUAWEI FreeClip、FreeClip 2、Galaxy Buds3、Galaxy Buds3 Pro、vivo TWS 5 Pro、HONOR Clip Pro、Xiaomi Buds 4 Pro、OPPO Enco X2、FreeBuds Pro 5、Beats Studio Pro、Powerbeats Pro 2）维护在远端 `site/artworks/`，推送官网后清单即生效，用户打开弹窗即可看到并选择性下载，无需发布新版本
- 下载的素材保存在 `~/Library/Application Support/BlueMate/Artworks/`，按清单中的 SHA-256 校验；远端清单和下载的文件会缓存，离线时仍可使用已下载素材；删除内置素材后会在偏好中记录，不再展示
- 命令行自检：`dist/BlueMate.app/Contents/MacOS/BlueMate --check-update` 打印 `update=latest` 或 `update=available … url=…`

## 欢迎 PR 更多产品动画

素材清单维护在 [`site/artworks/manifest.json`](site/artworks/manifest.json)，文件与清单同目录。目前包含 AirPods、AirPods Pro、AirPods Max 的 61 帧开盖动画（默认内置），HUAWEI FreeClip 的 61 帧开盖动画，以及 FreeClip 2、FreeBuds Pro 5、Beats Studio Pro、Powerbeats Pro 2 的静态配图。有新耳机的素材，欢迎直接提 PR 或在 Issue 里上传，合并后无需发版即可被用户下载：

1. 准备素材：61 帧序列排成 8 列、2880×2880 的透明背景 WebP 雪碧图（360×360 一格，按行优先排列，共 61 格）；静态图直接放单张 PNG。文件放入 `site/artworks/`
2. 在 `site/artworks/manifest.json` 添加条目：`id`、`title`、设备名称关键词 `keywords`（小写字母数字）、`animated`、`file`；动画需填 `columns`、`frameSize`、`frames`；只有需要随应用内置的素材才加 `"bundled": true`
3. 运行 `python3 scripts/update-artwork-manifests.py`，脚本会自动回填 `size` 与 `sha256`，并把 `bundled` 条目同步到 `Resources/Artworks/`
4. 运行 `swift test`（校验清单摘要、文件一致性与全部序列可解码），提交 PR 并写清产品型号与素材来源

没有代码也可以：在 [Issues](https://github.com/LeoonLiang/BlueMate/issues/new) 里提供素材，或者到 [官网](https://leoonliang.github.io/BlueMate/) 看看效果。

## 耳机素材

- [Apple AirPods](https://www.apple.com/airpods/) 的 AirPods、AirPods Pro 和 Max 系列使用官网 AR 模型离线渲染的 61 帧序列，打包为 WebP 雪碧图随应用内置（共约 1.2 MB）；运行时按格裁切播放
- [华为 FreeClip](https://consumer.huawei.com/cn/headphones/freeclip/) 使用官网充电盒和两张不同角度的耳机图合成 61 帧动画，同样打包为 WebP 雪碧图托管在 `site/artworks/clip.webp`。原图保存在 `Artwork/FreeClip`，安装 Pillow 后可在项目根目录运行 `python3 scripts/render-freeclip.py` 重新生成帧，再排成雪碧图并运行清单脚本
- FreeClip 2、Galaxy Buds3、Galaxy Buds3 Pro、vivo TWS 5 Pro、HONOR Clip Pro、Xiaomi Buds 4 Pro、OPPO Enco X2 使用官网透明产品渲染图合成 61 帧动画：三星两款用同画布的合盖 / 开盖图淡入表现开盖，vivo TWS 5 Pro 再用官方耳机弹出渲染图表现耳机升起，其余用开盖渲染图做弹出悬浮展示。原图保存在 `Artwork/<机型>`，安装 Pillow 后可在项目根目录运行 `python3 scripts/render-artworks.py` 一次重新生成全部 `site/artworks/*.webp`（`--only` 只渲染指定机型，`--preview` 输出帧预览）
- FreeBuds Pro 5、Beats Studio Pro、Powerbeats Pro 2 使用厂商产品图，托管在 `site/artworks/` 作为静态配图
- 素材随应用或远端清单离线/按需加载。厂商素材权利归原权利人，公开分发前请确认授权或替换素材

## 构建

```sh
./scripts/build-app.sh          # 输出 dist/BlueMate.app（ad-hoc 签名，内置 AppIcon.icns）
./scripts/build-dmg.sh          # 输出 dist/BlueMate.dmg（内含 Applications 替身，拖拽安装）
open dist/BlueMate.app          # 启动，菜单栏出现蓝牙符文图标
```

修改图标后运行 `./scripts/render-app-icon.sh` 从 `BlueMateIcon.appIconPNGData` 重新生成 `Resources/AppIcon.icns`。

自检（不开界面，打印解析出的设备和连接状态）：

```sh
swift test
swift build && .build/debug/BlueMate --selftest
```

## 发版

版本记录维护在本地 `CHANGELOG.md` 与 `Resources/Info.plist`：

1. 把本次改动写进 `CHANGELOG.md` 的 `[Unreleased]` 段落并提交
2. 运行 `./scripts/release.sh 1.1.0`：脚本会把 `[Unreleased]` 固化为 `## [1.1.0] - 日期`、同步 `Info.plist` 版本号并递增构建号、提交 `release: v1.1.0` 并推送 tag
3. 推送 `v*` 标签触发 [`.github/workflows/release.yml`](.github/workflows/release.yml)：在 `macos-26`（arm64）与 `macos-26-intel`（x86_64）上分别构建，校验 `lipo -archs`，打包为 `BlueMate-Apple-Silicon.zip` / `BlueMate-Intel.zip`（应用内更新用）与 `BlueMate-Apple-Silicon.dmg` / `BlueMate-Intel.dmg`（官网首次安装用），并把 `CHANGELOG.md` 中该版本的段落作为 Release 说明发布
4. 推送 `main` 触发 [`.github/workflows/pages.yml`](.github/workflows/pages.yml) 部署 `site/` 到 GitHub Pages；推送与 PR 触发 [`.github/workflows/ci.yml`](.github/workflows/ci.yml) 运行 `swift test`

## 依赖

- macOS 13+
- 构建需要 Xcode 26 或更高版本（Swift 5.9+ 工具链；`scripts/build-app.sh` 会用其 `clang` 编译内置的 blueutil）

## 结构

```
Sources/BlueMate/
  BlueMateApp.swift        入口（--selftest / --check-update / --render-icon / --action；启动 NSApplication + AppDelegate）
  AppDelegate.swift        NSStatusItem + NSPopover 管理、软件更新与素材库弹窗、默认排序位置
  BlueMateIcon.swift       自绘蓝牙符文菜单栏模板图标与应用图标（Resources/AppIcon.icns 与其同源）
  Models.swift             BTDevice / ScanResult / ConnectionTracker / ReminderMode
  Shell.swift              外部命令执行（临时文件重定向，防 Pipe 阻塞）
  BluetoothService.swift   system_profiler -json 解析、内置 blueutil 调用、快速状态查询、重启 bluetoothd、系统蓝牙图标显隐
  AppModel.swift           设备列表、主题与提醒偏好和操作状态
  ConnectionMonitor.swift  IOBluetooth 连接和断开事件
  ArtworkStore.swift       远端素材清单、按需下载/更新/删除与型号匹配
  Preferences.swift        登录项与面板外观
  UpdateChecker.swift      GitHubRelease 版本比较、下载、校验、替换与重启
  Dialogs.swift            NSAlert 确认框
  Views/
    ContentView.swift      主面板和设置（含软件更新入口与关于）
    DeviceListView.swift   设备分组和连接操作
    ConnectionPopup.swift  连接卡片、胶囊和电量显示
    UpdateDialogView.swift 软件更新弹窗（版本、更新内容与下载）
    ArtworkDialogView.swift 素材库弹窗（远端素材下载、更新与删除）
    HeadphoneArt.swift     WebP 雪碧图帧加载、缓存与播放
Resources/Artworks/       内置的 AirPods WebP 序列与内置清单
Resources/AppIcon.icns    应用图标（由 scripts/render-app-icon.sh 生成）
site/                      GitHub Pages 产品主页（index.html、assets/、artworks/ 远端素材清单）
scripts/
  build-app.sh             本地构建 dist/BlueMate.app（编译内置 blueutil）
  build-dmg.sh             把 dist/BlueMate.app 打成拖拽安装 DMG
  render-app-icon.sh       从 BlueMate --render-icon 生成 Resources/AppIcon.icns
  release.sh               发版：固化 CHANGELOG、更新 Info.plist、打 tag 推送
  update-artwork-manifests.py 回填素材摘要并把内置素材同步到 Resources/Artworks
  render-freeclip.py       用 Pillow 重新生成 FreeClip 帧序列
Vendor/blueutil/           内置的 blueutil 2.14.0 源码与 MIT 许可
.github/workflows/         release.yml / pages.yml / ci.yml
CHANGELOG.md               版本记录（Release 说明来源）
```

## 许可

代码以 [MIT License](LICENSE) 开源。

内置的 [blueutil](https://github.com/toy/blueutil) 2.14.0 以 MIT License 分发，许可文本见 `Vendor/blueutil/LICENSE.txt`。

Apple AirPods、HUAWEI FreeClip、Beats 等产品图与模型渲染序列的权利归原权利人，随应用分发仅用于产品功能展示，不随 MIT 协议授权。
