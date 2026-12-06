# Aura (FocusPointer) — macOS Presentation Pointer & Region Highlighter

<div align="center">

**Precision visual feedback for clicks and screen regions — built natively for macOS**

[![Build and Test](https://github.com/LumingWyy/FocusPointer/actions/workflows/build-test.yml/badge.svg)](https://github.com/LumingWyy/FocusPointer/actions/workflows/build-test.yml)
[![Release](https://img.shields.io/github/v/release/LumingWyy/FocusPointer)](https://github.com/LumingWyy/FocusPointer/releases)
[![License](https://img.shields.io/github/license/LumingWyy/FocusPointer)](LICENSE)
[![macOS](https://img.shields.io/badge/macOS-13.0+-blue.svg)](https://www.apple.com/macos/)

[English](#english) • [中文](#中文)

</div>

---

<a name="english"></a>
## 📖 Overview

**Aura** is an ultra-lightweight, native macOS utility designed for technical presentations, live coding, online teaching, and remote collaboration. Powered by a GPU-accelerated Core Animation (`CAGradientLayer` + `CAShapeLayer`) compositor engine, it renders silky 60/120Hz ProMotion cursor halos and region spotlight frames with **0% CPU overhead when idle**.

### Highlights

- **🧠 Smart Dual Mode**: Shows a luminous cursor halo on click and seamlessly expands into a rounded spotlight frame as you drag — plus dedicated **Cursor Halo** and **Region Frame** modes.
- **⚡ ProMotion Core Animation Engine**: Offloads rotating conic gradients and vector bloom directly to macOS `WindowServer` GPU with zero idle CPU/VRAM footprint and generation-guarded fade transitions.
- **🎨 8 Curated High-Contrast Themes**: Rainbow, Blue, Green, Red, Purple, Sunset, Aurora, and Solar Gold — engineered for high visibility on both dark IDEs and white presentation slides.
- **🎛️ Control-Center Menu Bar Popover**: Switch modes, themes, stroke thickness, or ping your cursor in one click directly from the menu bar.
- **🧪 Interactive Live Stage**: Test click halos, drag regions, glow, tint, and fade timing live on Dark or Light backdrops inside Settings.
- **🔒 Privacy First**: 100% local execution, zero network requests, zero telemetry.

---

## ⌨️ Global Keyboard Shortcuts

| Action | Shortcut |
| :--- | :--- |
| Toggle Highlight On / Off | `⌃` + `⌥` + `⌘` + `H` |
| Locate Cursor (Spotlight Pulse) | `⌃` + `⌥` + `⌘` + `F` |
| Open Aura Settings | `⌃` + `⌥` + `⌘` + `,` |

---

## 💾 Installation

1. Visit the [Releases page](https://github.com/LumingWyy/FocusPointer/releases).
2. Download the latest `Aura-x.x.x.dmg`.
3. Drag **Aura** into **Applications** and grant **Accessibility** permission when prompted.

---

## 🛠️ Development

### Requirements
- macOS 13.0+
- Xcode 15.0+ & Swift 5.9+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

### Build & Test
```bash
git clone https://github.com/LumingWyy/FocusPointer.git
cd FocusPointer
brew install xcodegen
xcodegen generate
xcodebuild test -project Aura.xcodeproj -scheme Aura -destination 'platform=macOS'
```

---

<a name="中文"></a>
# 中文说明

## 📖 简介

**Aura (FocusPointer)** 是一款专为技术演示、在线教学、代码讲解与远程协作打造的原生 macOS 鼠标聚光与框选高亮工具。底层采用纯 Core Animation (`CAGradientLayer` + `CAShapeLayer`) GPU 离屏合成架构，原生支持 60/120Hz ProMotion 丝滑渲染，在后台闲置时保持 **0% CPU 与 0 帧缓冲内存占用**。

### 核心特性

- **🧠 智能双模交互 (Smart Mode)**：点击即显光标聚光环，拖拽超过阈值自动丝滑切换为圆角区域聚光框；同时支持纯 **光标光环 (Cursor Halo)** 与 **框选区域 (Region Frame)** 模式。
- **⚡ 纯 GPU 渲染与零闲置开销**：圆锥旋转渐变与双层矢量辉光完全交由 macOS `WindowServer` GPU 驱动；暂停态事件入口零分配短路，支持跨多显示器无缝拖拽与全屏应用（Keynote / 浏览器）覆盖。
- **🎨 8 款高对比度精选主题**：彩虹、海洋蓝、翡翠绿、珊瑚红、星云紫、日落流光、极光青紫、流金琥珀，深色代码编辑器与浅色幻灯片均清晰醒目。
- **🎛️ 控制中心风格菜单栏面板**：无需打开设置即可在菜单栏一键切换模式、主题、线宽与闪现定位光标。
- **🧪 实时交互预览舞台**：设置窗口内置深/浅双背景画布，可直接点击或拖拽实时预览光环、波纹脉冲、外发光与聚光底色效果。
- **🔒 隐私纯粹**：100% 本地运行，无任何网络请求与数据收集，MIT 开源许可。

---

## ⌨️ 全局快捷键

| 功能 | 快捷键 |
| :--- | :--- |
| 启用 / 暂停高亮 | `⌃` + `⌥` + `⌘` + `H` |
| 闪现定位当前光标 | `⌃` + `⌥` + `⌘` + `F` |
| 打开偏好设置面板 | `⌃` + `⌥` + `⌘` + `,` |

---

## 📄 License

[MIT License](LICENSE)
