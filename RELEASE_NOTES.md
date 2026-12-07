## 🎉 Aura v1.3 — Custom Quick-Toggle Shortcuts & Zero Permission Prompts

**Aura v1.3** adds an interactive click-to-record global shortcut customization studio (supporting both modifier combos and single-key `F1–F20` instant toggles) powered by macOS's native Carbon `EventHotKey` engine, and completely eliminates recurring Accessibility permission reminders.

**Aura v1.3** 新增点击即录制的自定义全局快捷键系统（同时支持组合键与 `F1–F20` 单键一键开关），底层切换至原生 Carbon `EventHotKey` 热键引擎，并彻底移除所有重复的辅助功能权限提醒与弹窗打扰。

### ✨ What's New in v1.3 / v1.3 更新亮点
- **⌨️ Custom Quick-Toggle Shortcut Recorder / 自定义快捷开启与关闭热键**：
  - Click any shortcut box in **Settings → Quick Toggle & Global Shortcuts** to record your own key combination with live modifier keycap preview, or pick one-click presets (`⌃⌥⌘H`, `⌘⇧X`, `⌥Space`, `F6`).
  - Supports **single Function keys (`F1–F20`)** without modifiers for instant one-finger toggling during presentations, plus customizable shortcuts for **Locate Cursor** and **Open Settings**, automatic conflict resolution, `Delete` to disable, and `↺` one-click reset.
  - 在设置面板点击快捷键框即可自由录制专属按键（支持实时修饰键预览，以及 `⌃⌥⌘H`、`⌘⇧X`、`⌥Space`、`F6` 一键预设）；支持 **`F1–F20` 单键直接开关**，菜单栏实时同步当前快捷键提示。
- **🔕 Silent Zero-Prompt Permission Experience / 零权限打扰体验**：
  - Migrated global hotkeys to macOS native `Carbon.HIToolbox` (`RegisterEventHotKey`), which works globally across all apps **without** requiring Accessibility TCC prompts.
  - Completely removed startup `AXIsProcessTrustedWithOptions` popups, automatic System Settings redirects, and permission warning banners in both the Menu Bar and Settings window.
  - 全局热键底层改用无需辅助功能授权即可跨应用响应的原生 `RegisterEventHotKey`；彻底移除启动时的权限弹窗索取、自动跳转系统设置与界面上的权限提醒横幅。

### ⚡ Core Capabilities (from v1.2) / 核心特性
- **0% Idle CPU & VRAM GPU Engine**: Pure Core Animation (`CAGradientLayer` + dual-layer vector `CAShapeLayer`) compositor running at 60/120Hz ProMotion.
- **Smart Dual Mode**: Cursor halo + click pulse ripple on click, seamlessly expanding into a rounded spotlight frame on drag (`>= 8pt`).
- **8 High-Contrast Color Themes**: `Rainbow` · `Blue` · `Green` · `Red` · `Purple` · `Sunset` · `Aurora` · `Solar Gold`.
- **Interactive Live Stage**: Test dark/light presentation backdrops directly inside Settings.

### 📥 Installation / 安装说明
1. Download `Aura-1.3.dmg` below and open the disk image / 下载下方 `Aura-1.3.dmg` 并打开镜像。
2. Drag **Aura** into **Applications** and launch / 将 **Aura** 拖入 **Applications（应用程序）** 文件夹即可直接运行。
