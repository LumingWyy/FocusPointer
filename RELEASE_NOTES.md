## 🎉 Aura v1.2 — GPU Performance Engine & Native macOS UI Redesign

**Aura v1.2** brings a ground-up Core Animation GPU rendering overhaul, Smart click-to-frame dual highlighting, 8 high-contrast gradient themes, a Control-Center menu bar popover, and an interactive live preview studio.

**Aura v1.2** 带来底层纯 GPU 渲染架构重构、智能点击/框选双模交互、8 款高对比度渐变主题、控制中心风格菜单栏面板与实时交互预览舞台。

### ⚡ Performance Highlights / 核心性能优化
- **0% Idle CPU & VRAM (`HighlightWindow`)**: Replaced the full-screen SwiftUI `TimelineView` overlay with a pure Core Animation (`CAGradientLayer` + dual-layer vector `CAShapeLayer`) compositor driven directly by macOS `WindowServer` at 60/120Hz ProMotion.
  - **纯 GPU 离屏合成与零闲置开销**：移除全屏常驻刷新的 SwiftUI `TimelineView`，改由 `WindowServer` 硬件驱动 60/120Hz 圆锥渐变与双层矢量辉光，闲置时 **0% CPU、0 显存占用**。
- **Flicker-Free Rapid Clicking & Full-Screen Support**: Generation-guarded fade animations eliminate rapid-click race conditions; `.fullScreenAuxiliary` and dynamic screen unioning support full-screen Keynote/browsers and multi-monitor drags.
  - **消除连击闪烁与全屏演示支持**：代数令牌机制彻底修复快速连击时的淡出竞态闪烁；完整支持全屏 Keynote / 浏览器覆盖与跨显示器无缝拖拽。
- **Zero-Overhead Pause & Drag Deduplication**: Short-circuits global mouse callbacks when paused without revoking Accessibility trust, and coalesces sub-pixel (`< 0.5pt`) mouse drag events.
  - **暂停态零开销短路与亚像素去重**：禁用态在事件入口直接短路返回且不重复触发权限弹窗，合并高回报率鼠标亚像素位移。

### ✨ UI & Interaction Upgrades / 界面与交互升级
- **Smart Mode + Click Pulse Ripple / 智能双模与点击脉冲**：
  - **Smart** (Default): Instant cursor halo + expanding ripple on click, smoothly expanding into a rounded spotlight frame when dragging (`>= 8pt`).
  - **Cursor Halo**: Circular spotlight ring smoothly follows the pointer.
  - **Region Frame**: Precision rounded spotlight box for framing screen regions.
  - Optional **Right-Click Highlighting** support (`支持右键点击高亮`).
- **8 Curated Color Themes / 8 款精选渐变主题**：
  - `Rainbow` · `Blue` · `Green` · `Red` · `Purple` · `Sunset` · `Aurora` · `Solar Gold` (100% backward-compatible with existing saved preferences).
- **Control-Center Menu Bar Popover / 控制中心风格菜单栏面板**：
  - One-click toggle, mode switcher, 8-theme quick strip, stroke thickness selector, cursor locator, and Accessibility status guide.
- **Interactive Studio Settings / 全新设置面板与实时交互舞台**：
  - Built-in **Dark / Light** interactive preview canvas (click & drag live inside Settings), plus Halo Size, Fade-Out Speed (`0.18s` / `0.4s` / `0.8s`), Outer Glow, and Spotlight Tint controls.

### ⌨️ Global Keyboard Shortcuts / 全局快捷键
| Action / 功能 | Shortcut / 快捷键 |
| :--- | :--- |
| Toggle Highlight / 启用或暂停高亮 | `⌃` + `⌥` + `⌘` + `H` |
| Locate Cursor / 闪现定位当前光标 | `⌃` + `⌥` + `⌘` + `F` |
| Open Settings / 打开设置面板 | `⌃` + `⌥` + `⌘` + `,` |

### 📥 Installation / 安装说明
1. Download `Aura-1.2.dmg` below and open the disk image / 下载下方 `Aura-1.2.dmg` 并打开镜像。
2. Drag **Aura** into **Applications** / 将 **Aura** 拖入 **Applications（应用程序）** 文件夹。
3. Grant **Accessibility** permission in `System Settings > Privacy & Security > Accessibility` / 首次运行在「系统设置 > 隐私与安全性 > 辅助功能」中开启授权。
