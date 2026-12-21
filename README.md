# SmallScreen

A tiny macOS menu bar app for a remote desktop at the size you choose. Includes eight presets, a custom size with automatic rollback, and optional launch at login. MIT licensed.

无显示器的 Mac 远程连接时，系统可能只提供 1920 × 1080。SmallScreen 创建一个独立的虚拟屏幕，在菜单栏点显示器图标就能换尺寸。默认 **1280 × 800**，适合希望放大文字、减少传输像素的场景。实际画质和带宽还取决于远程客户端与网络。

## 使用

1. 从 [Releases](../../releases/latest) 下载 DMG，打开后将 SmallScreen 拖至 Applications。也可解压 ZIP 安装。发布包适用于 Apple 芯片和 Intel Mac，使用本地签名，未经 Apple 公证。也可以按下方步骤自行编译。
2. 在菜单栏选择分辨率。若接着实体屏幕，通常会新增扩展屏，请在支持切屏的远程客户端中选择 SmallScreen。它不改写实体屏的支持列表。
3. 需要其他尺寸时，选「自定义…」，输入宽和高，点「试用」。新尺寸生效后 15 秒内点「保留」，否则自动恢复。菜单只记住最近一次保留的自定义尺寸。选择「删除自定义分辨率」即可移除它。如果正在使用该尺寸，会先切回 1280 × 800。
4. 「登录时启动」默认关闭。退出应用会移除虚拟屏幕。它只在用户登录后工作，不能改变开机登录界面。

| 比例 | 预设尺寸 |
| --- | --- |
| 16:10 | 1152 × 720、1280 × 800、1440 × 900、1600 × 1000、1920 × 1200 |
| 16:9 | 1280 × 720、1600 × 900、1920 × 1080 |

自定义范围为宽 640–4096、高 480–4096，总像素不超过 4096 × 2160。按 1 倍、60 Hz 请求，实际可用尺寸取决于系统。切换时远程软件可能需要重连。

## Build / 本地编译

macOS 13+ deployment target, Xcode Command Line Tools. No third-party dependencies. Tested on an M4 Mac mini running macOS 27.3 without a physical display. Other configurations are unverified.

```sh
./build.sh
open build/SmallScreen.app
# Build a universal DMG, ZIP and SHA-256 manifest in dist/
./build.sh package
```

Download the [universal DMG](https://github.com/liyunpeng84/SmallScreen/releases/latest) and drag SmallScreen to Applications. The ad hoc signed builds are not notarized. You can also build from source.

Click the display icon in the menu bar. Select a preset or choose **Custom…** to preview a new size for 15 seconds. Keep it to save it. **Remove Custom Size** clears that slot and returns to 1280 × 800 if active. With a physical monitor attached, select the additional SmallScreen display in your remote client. Quit to remove it.

Uses the undocumented CoreGraphics CGVirtualDisplay API, which can change with macOS updates. See also [Chromium's virtual display tests](https://chromium.googlesource.com/chromium/src/+/cca923fbde2d338f3730885e0dbe734eee8465a2/ui/display/mac/test/virtual_display_mac_util.mm).
