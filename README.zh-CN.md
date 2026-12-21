<p align="center"><img src="docs/icon.png" width="88" alt=""></p>

# SmallScreen · 给远程 Mac 选个合适的分辨率

[English](README.md) · [下载最新版](https://github.com/liyunpeng84/SmallScreen/releases/latest) · [从源码编译](#从源码编译) · [MIT 许可](LICENSE)

Mac 没接显示器，系统只让选 1920 × 1080？SmallScreen 会创建一块虚拟屏幕，点菜单栏就能调整大小。默认 **1280 × 800**。在同一个远程窗口里完整显示桌面时，字会更大，每帧像素也少了约一半。实际清晰度和带宽取决于网络和远程软件。

## 安装

打开 **苹果菜单 → 关于本机**，查看「芯片」或「处理器」。需要 macOS 13 或更高版本。

| 你的 Mac | 拖入「应用程序」安装 | 也可下载 ZIP |
| --- | --- | --- |
| Apple 芯片（M 系列） | [Apple 芯片版 DMG](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-arm64-unnotarized.dmg) | [arm64 ZIP](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-arm64-unnotarized.zip) |
| Intel 处理器 | [Intel 版 DMG](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-x86_64-unnotarized.dmg) | [x86_64 ZIP](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-x86_64-unnotarized.zip) |

选一个文件即可。升级前先退出旧版。打开 DMG，把 SmallScreen 拖到「应用程序」，再从那里打开。如果下载的是 ZIP，解压后把应用移到同一位置。发布包使用本地签名，未经 Apple 公证。如果 macOS 阻止打开，可以从源码编译。

## 选择分辨率

点菜单栏的**显示器图标**，当前尺寸旁边有对勾。接了实体显示器时，通常会多出一块扩展屏。请在支持切换屏幕的远程软件里选 **SmallScreen**。实体屏的分辨率列表不会改变。

| 比例 | 预设尺寸 |
| --- | --- |
| 16:10 | 1152 × 720 · **1280 × 800** · 1440 × 900 · 1600 × 1000 · 1920 × 1200 |
| 16:9 | 1280 × 720 · 1600 × 900 · 1920 × 1080 |

- 选「自定义…」，填写宽和高，点「试用」。15 秒内点「保留」才会保存，否则自动恢复。菜单只保留最近一个自定义尺寸。
- 选「删除自定义分辨率」可以清掉这条记录。若正在使用该尺寸，会先切回 1280 × 800。
- 「登录时启动」默认关闭，开启后在用户登录后生效。选「退出并恢复原屏幕」会移除虚拟屏，重新打开会用上次保存的尺寸。

自定义宽度为 640–4096，高度为 480–4096，总像素不超过 8,847,360。应用请求 1 倍缩放、60 Hz，具体尺寸以系统支持为准。切换后如果画面停住，尝试重新连接远程桌面。

## 从源码编译

安装 Xcode 命令行工具后，在源码目录执行以下命令。

```sh
./build.sh
open build/SmallScreen.app
```

执行 `./build.sh package` 会在 `dist/` 下分别生成 Apple 芯片和 Intel 的 DMG、ZIP 以及 SHA256SUMS.txt 校验文件。无需第三方依赖。

工具使用未公开的 CoreGraphics CGVirtualDisplay 接口，系统升级后可能发生变化。已在无显示器的 M4 Mac mini（macOS 27.3）上实际操作验证。自动构建会分别检查两种架构的安装包并运行非交互自检。另见 [Chromium 虚拟显示器测试代码](https://chromium.googlesource.com/chromium/src/+/cca923fbde2d338f3730885e0dbe734eee8465a2/ui/display/mac/test/virtual_display_mac_util.mm)。
