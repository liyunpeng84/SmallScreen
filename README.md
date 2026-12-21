<p align="center"><img src="docs/icon.png" width="88" alt=""></p>

# SmallScreen · Choose a resolution for your remote Mac

[简体中文](README.zh-CN.md) · [Download](https://github.com/liyunpeng84/SmallScreen/releases/latest) · [Build from source](#build-from-source) · [MIT license](LICENSE)

If your Mac has no monitor and only offers 1920 × 1080, SmallScreen gives you a virtual display you can resize from the menu bar. It starts at **1280 × 800**. When you fit the desktop to the same remote window, text looks larger and each frame has about half as many pixels. Actual bandwidth and clarity depend on your remote client.

## Install

Open **Apple menu → About This Mac** and check the chip or processor. Requires macOS 13 or later.

| Your Mac | Drag to Applications | ZIP alternative |
| --- | --- | --- |
| Apple silicon (M series) | [Apple silicon DMG](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-arm64-unnotarized.dmg) | [arm64 ZIP](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-arm64-unnotarized.zip) |
| Intel processor | [Intel DMG](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-x86_64-unnotarized.dmg) | [x86_64 ZIP](https://github.com/liyunpeng84/SmallScreen/releases/download/v1.0.1/SmallScreen-1.0.1-x86_64-unnotarized.zip) |

Download one file. Quit any running copy before upgrading. Open the DMG and drag SmallScreen into Applications, or unzip and move the app there. Open SmallScreen from Applications. These builds use an ad hoc signature and are not notarized by Apple. If macOS blocks the download, you can build locally.

## Pick a size

Click the **display icon** in the menu bar. A checkmark shows the current size. With a physical monitor attached, SmallScreen normally adds an extended desktop. Select **SmallScreen** in your remote client if it supports display switching. Existing monitor modes are unchanged.

| Aspect ratio | Presets |
| --- | --- |
| 16:10 | 1152 × 720 · **1280 × 800** · 1440 × 900 · 1600 × 1000 · 1920 × 1200 |
| 16:9 | 1280 × 720 · 1600 × 900 · 1920 × 1080 |

- **Custom…** → enter width and height → **Try**. Choose **Keep** within 15 seconds or the previous size returns. The menu remembers one custom size.
- **Remove Custom Size** forgets that size. If active, it switches to 1280 × 800 first.
- **Launch at Login** is optional and starts after sign-in. **Quit & Restore Display** removes the virtual display. Reopen the app to use your last saved size.

Custom sizes accept widths of 640–4096 and heights of 480–4096, up to 8,847,360 pixels total. SmallScreen requests 1× at 60 Hz. macOS may reject some sizes. If the remote view freezes after a switch, reconnect.

## Build from source

With Xcode Command Line Tools installed, run these commands in the source directory.

```sh
./build.sh
open build/SmallScreen.app
```

Run `./build.sh package` to build separate arm64 and x86_64 DMGs and ZIPs plus SHA256SUMS.txt in `dist/`. No third-party dependencies.

SmallScreen uses the undocumented CoreGraphics CGVirtualDisplay API, which may change with macOS updates. Tested interactively on a headless M4 Mac mini running macOS 27.3. CI verifies each architecture's packages and runs a non-interactive self-check. See [Chromium’s virtual display tests](https://chromium.googlesource.com/chromium/src/+/cca923fbde2d338f3730885e0dbe734eee8465a2/ui/display/mac/test/virtual_display_mac_util.mm).
