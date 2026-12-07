# Changelog / 版本更新日志

All notable changes to **Aura (FocusPointer)** are documented in this file.

## [1.3] - 2026-12-07

### ✨ Features & UX / 新功能与体验优化
- **Customizable Global Keyboard Shortcuts**: Added an interactive click-to-record shortcut recorder in Settings for **Toggle Highlight On/Off**, **Locate Cursor Spotlight**, and **Open Settings**, complete with live modifier keycap previews, 1-click presets (`⌃⌥⌘H`, `⌘⇧X`, `⌥Space`, `F6`), single-key `F1–F20` support, automatic duplicate conflict resolution, and dynamic shortcut badges in the Menu Bar popover.
  - **自定义全局快捷键录制器**：支持在设置面板中自由点击录制「开启/关闭高亮」「闪现定位光标」「打开设置」快捷键，提供修饰键实时预览、常用一键预设（`⌃⌥⌘H`、`⌘⇧X`、`⌥Space`、`F6`）以及 `F1–F20` 单键触发支持，菜单栏同步展示当前快捷键。
- **Native Carbon HotKey Engine & Zero Permission Nagging**: Migrated `KeyboardShortcutMonitor` to `Carbon.HIToolbox` (`RegisterEventHotKey`) so global shortcuts work reliably across all apps and ad-hoc updates without Accessibility prompts; removed all startup `AXIsProcessTrustedWithOptions` popups, automatic System Settings redirects, and permission reminder banners from `MouseEventMonitor`, `MenuBarView`, and `SettingsView`.
  - **原生 Carbon 热键引擎与零权限提醒**：全局热键切换至无需辅助功能权限的 `RegisterEventHotKey`；彻底移除启动时的权限弹窗、自动打开系统设置及菜单栏/设置页中的所有权限提醒提示。

## [1.2] - 2026-12-06

### ⚡ Performance / 性能优化
- **Pure Core Animation GPU Engine (`HighlightWindow`)**: Replaced the full-screen always-ticking SwiftUI `NSHostingView` + `TimelineView` with a zero-backing-store `HighlightCanvasView` powered by `CAGradientLayer(type: .conic)` and dual-layer vector `CAShapeLayer` bloom. Gradient rotation is now offloaded 100% to macOS `WindowServer` at native 60/120Hz ProMotion, dropping idle CPU and VRAM usage to **0%**.
  - **纯 GPU Core Animation 离屏合成引擎**：移除旧版全屏常驻刷新的 SwiftUI `TimelineView`，改用根图层零显存占用的 `HighlightCanvasView`（圆锥渐变 `CAGradientLayer` + 双层矢量辉光 `CAShapeLayer`），由 `WindowServer` 原生驱动 60/120Hz 动画，闲置状态下实现 **0% CPU 与 0 显存占用**。
- **Generation-Guarded Transitions**: Added monotonic `animationGeneration` tokens to eliminate fade-out race conditions during rapid consecutive clicks, and automatically release layer paths and window frames upon fade completion.
  - **代数令牌防竞态淡出**：引入单调递增的 `animationGeneration` 令牌，彻底修复快速连击时旧淡出回调误关新点击高亮框的问题，并在淡出结束后自动回收窗口与图层资源。
- **Zero-Overhead Paused Monitor & Sub-Pixel Coalescing (`MouseEventMonitor`)**: Short-circuits global event callbacks before main-thread dispatch when paused, deduplicates `< 0.5pt` high-polling-rate drag events, and reuses shared `JSONEncoder`/`JSONDecoder` instances in `SettingsManager`.
  - **暂停态零开销短路与亚像素去重**：禁用高亮时在全局监听入口零分配直接返回（同时保留授权状态不重复弹窗），合并 `< 0.5pt` 高回报率鼠标微位移事件，消除主线程调度洪泛。
- **Full-Screen Presentation & Multi-Monitor Support**: Added `.fullScreenAuxiliary` window behavior for Keynote/browser full-screen spaces and dynamic cross-display canvas unioning during multi-monitor drags.
  - **全屏演示与跨屏无缝适配**：新增 `.fullScreenAuxiliary` 行为以支持全屏 Keynote / 浏览器演示空间，并支持跨多显示器无缝拖拽扩展与 Retina 缩放自适应。

### ✨ Features & UI Redesign / 新功能与界面重塑
- **Smart Dual Highlight Mode**: Added **Smart** mode (default: renders a cursor halo with an expanding click-ripple pulse on mouse-down, and seamlessly transitions into a rounded spotlight frame when dragging `>= 8pt`), alongside dedicated **Cursor Halo** and **Region Frame** modes.
  - **三大高亮模式与点击脉冲波纹**：新增默认 **Smart 智能双模**（点击显示聚光环与扩散波纹脉冲，拖拽超过 `8pt` 自动展开为圆角区域聚光框），同时提供纯 **Cursor Halo（光标光环）** 与 **Region Frame（框选区域）** 模式，修复旧版单击仅显示微小圆点的问题。
- **8 Curated Closed-Loop Color Themes**: Expanded to **Rainbow, Blue, Green, Red, Purple, Sunset, Aurora, and Solar Gold** with backward-compatible `UserDefaults` persistence.
  - **8 款高对比度闭环渐变主题**：在完全兼容旧版配置存档的前提下，新增 **Sunset（日落流光）**、**Aurora（极光青紫）** 与 **Solar Gold（流金琥珀）** 共 8 款无缝闭合渐变主题。
- **Control-Center Menu Bar Popover**: Upgraded `MenuBarExtra` to `.menuBarExtraStyle(.window)` with a dynamic status icon, 1-click toggle, quick mode/theme/thickness switchers, cursor spotlight locator, and live Accessibility permission banner.
  - **控制中心风格菜单栏面板**：升级为现代化悬浮控制面板，无需打开设置即可一键切换开关、模式、8 款主题、描边粗细与闪现定位光标，并实时提示辅助功能授权状态。
- **Interactive Studio Settings Window**: Redesigned `SettingsView` with a transparent unified titlebar, **Dark / Light Interactive Preview Stage** (click and drag directly inside the preview canvas), halo diameter & fade-out speed controls, outer glow & inner spotlight tint sliders, optional right-click highlighting, fixed window close behavior, and unified global shortcuts (`⌃⌥⌘H`, `⌃⌥⌘F`, `⌃⌥⌘,`).
  - **全新设置面板与实时交互预览舞台**：内置支持深色代码 / 浅色幻灯片双背景切换的实时交互画布（可直接在画布内点击与拖拽测试），新增光环尺寸、淡出速度、外发光强度、区域聚光底色与右键高亮开关，修复关闭按钮失效问题，并统一全局快捷键。

## [1.1] - 2025-10-23

### Added & Changed
- Added drag-rectangle region highlighting and animated rotating gradient stroke.
- Added global keyboard shortcut (`⌃⌥⌘H`) to toggle highlighting.
- Updated theme color palettes and English UI labels.

## [1.0.1] - 2025-10-16

### Changed
- Improved app icon assets, packaging scripts, and unit test suite.

## [1.0] - 2025-10-10

### Added
- Initial release of Aura for macOS 13.0+ with menu bar integration, click highlighting, 5 color themes, and 3 border thickness options.
