import SwiftUI
import AppKit
import Carbon.HIToolbox

/// 高亮效果设置
/// 用户可自定义的配置选项（完全向后兼容旧版持久化数据）
struct HighlightSettings: Codable, Equatable {
    /// 边框厚度
    var borderThickness: BorderThickness = .medium

    /// 颜色主题
    var colorTheme: ColorTheme = .rainbow

    /// 高亮交互模式（智能 / 光标光环 / 框选区域）
    var highlightMode: HighlightMode = .smart

    /// 光环尺寸倍率
    var haloScale: HaloScale = .regular

    /// 松开后渐隐速度
    var fadeSpeed: FadeSpeed = .balanced

    /// 外发光强度 (0.0 ... 1.0)
    var glowIntensity: Double = 0.65

    /// 区域内部微弱聚光填充透明度 (0.0 ... 0.25)
    var fillOpacity: Double = 0.06

    /// 是否启用动态旋转渐变动画
    var animateGradient: Bool = true

    /// 按下瞬间是否显示点击波纹脉冲
    var showClickRipple: Bool = true

    /// 是否同时高亮鼠标右键点击与拖拽
    var highlightRightClick: Bool = false

    /// 启动应用时是否自动打开设置窗口
    var showSettingsOnLaunch: Bool = false

    /// 自定义快捷键：开启 / 关闭高亮
    var toggleShortcut: KeyboardShortcut = .defaultToggle

    /// 自定义快捷键：闪现定位当前光标
    var flashShortcut: KeyboardShortcut = .defaultFlash

    /// 自定义快捷键：打开设置面板
    var settingsShortcut: KeyboardShortcut = .defaultSettings

    // MARK: - Computed Metrics

    /// 结合厚度档位与倍率后的实际光环直径
    var effectiveHaloDiameter: CGFloat {
        borderThickness.circleSize * haloScale.multiplier
    }

    // MARK: - Initialization

    init(
        borderThickness: BorderThickness = .medium,
        colorTheme: ColorTheme = .rainbow,
        highlightMode: HighlightMode = .smart,
        haloScale: HaloScale = .regular,
        fadeSpeed: FadeSpeed = .balanced,
        glowIntensity: Double = 0.65,
        fillOpacity: Double = 0.06,
        animateGradient: Bool = true,
        showClickRipple: Bool = true,
        highlightRightClick: Bool = false,
        showSettingsOnLaunch: Bool = false,
        toggleShortcut: KeyboardShortcut = .defaultToggle,
        flashShortcut: KeyboardShortcut = .defaultFlash,
        settingsShortcut: KeyboardShortcut = .defaultSettings
    ) {
        self.borderThickness = borderThickness
        self.colorTheme = colorTheme
        self.highlightMode = highlightMode
        self.haloScale = haloScale
        self.fadeSpeed = fadeSpeed
        self.glowIntensity = min(max(glowIntensity, 0.0), 1.0)
        self.fillOpacity = min(max(fillOpacity, 0.0), 0.25)
        self.animateGradient = animateGradient
        self.showClickRipple = showClickRipple
        self.highlightRightClick = highlightRightClick
        self.showSettingsOnLaunch = showSettingsOnLaunch
        self.toggleShortcut = toggleShortcut
        self.flashShortcut = flashShortcut
        self.settingsShortcut = settingsShortcut
    }

    // MARK: - Backward-Compatible Codable

    private enum CodingKeys: String, CodingKey {
        case borderThickness
        case colorTheme
        case highlightMode
        case haloScale
        case fadeSpeed
        case glowIntensity
        case fillOpacity
        case animateGradient
        case showClickRipple
        case highlightRightClick
        case showSettingsOnLaunch
        case toggleShortcut
        case flashShortcut
        case settingsShortcut
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.borderThickness = try container.decodeIfPresent(BorderThickness.self, forKey: .borderThickness) ?? .medium
        self.colorTheme = try container.decodeIfPresent(ColorTheme.self, forKey: .colorTheme) ?? .rainbow
        self.highlightMode = try container.decodeIfPresent(HighlightMode.self, forKey: .highlightMode) ?? .smart
        self.haloScale = try container.decodeIfPresent(HaloScale.self, forKey: .haloScale) ?? .regular
        self.fadeSpeed = try container.decodeIfPresent(FadeSpeed.self, forKey: .fadeSpeed) ?? .balanced

        let decodedGlow = try container.decodeIfPresent(Double.self, forKey: .glowIntensity) ?? 0.65
        self.glowIntensity = min(max(decodedGlow, 0.0), 1.0)

        let decodedFill = try container.decodeIfPresent(Double.self, forKey: .fillOpacity) ?? 0.06
        self.fillOpacity = min(max(decodedFill, 0.0), 0.25)

        self.animateGradient = try container.decodeIfPresent(Bool.self, forKey: .animateGradient) ?? true
        self.showClickRipple = try container.decodeIfPresent(Bool.self, forKey: .showClickRipple) ?? true
        self.highlightRightClick = try container.decodeIfPresent(Bool.self, forKey: .highlightRightClick) ?? false
        self.showSettingsOnLaunch = try container.decodeIfPresent(Bool.self, forKey: .showSettingsOnLaunch) ?? false
        self.toggleShortcut = try container.decodeIfPresent(KeyboardShortcut.self, forKey: .toggleShortcut) ?? .defaultToggle
        self.flashShortcut = try container.decodeIfPresent(KeyboardShortcut.self, forKey: .flashShortcut) ?? .defaultFlash
        self.settingsShortcut = try container.decodeIfPresent(KeyboardShortcut.self, forKey: .settingsShortcut) ?? .defaultSettings
    }

    // MARK: - Keyboard Shortcut

    /// 可持久化的全局快捷键模型（与硬件键盘布局解耦，支持组合键与独立功能键 F1-F20）
    struct KeyboardShortcut: Codable, Equatable {
        /// 标准化修饰键位掩码
        static let controlBit: UInt = 1 << 0
        static let optionBit: UInt  = 1 << 1
        static let shiftBit: UInt   = 1 << 2
        static let commandBit: UInt = 1 << 3

        /// macOS Virtual KeyCode
        var keyCode: UInt16

        /// 标准化修饰键掩码
        var modifiers: UInt

        /// 是否启用该快捷键
        var isEnabled: Bool = true

        // MARK: - Presets

        /// 默认开启/关闭快捷键：⌃⌥⌘H
        static let defaultToggle = KeyboardShortcut(
            keyCode: UInt16(kVK_ANSI_H),
            modifiers: controlBit | optionBit | commandBit
        )

        /// 默认闪现定位快捷键：⌃⌥⌘F
        static let defaultFlash = KeyboardShortcut(
            keyCode: UInt16(kVK_ANSI_F),
            modifiers: controlBit | optionBit | commandBit
        )

        /// 默认打开设置快捷键：⌃⌥⌘,
        static let defaultSettings = KeyboardShortcut(
            keyCode: UInt16(kVK_ANSI_Comma),
            modifiers: controlBit | optionBit | commandBit
        )

        /// 常用一键预设（供用户快速选用）
        static let quickTogglePresets: [(label: String, shortcut: KeyboardShortcut)] = [
            ("⌃⌥⌘H", .defaultToggle),
            ("⌘⇧X", KeyboardShortcut(keyCode: UInt16(kVK_ANSI_X), modifiers: commandBit | shiftBit)),
            ("⌥Space", KeyboardShortcut(keyCode: UInt16(kVK_Space), modifiers: optionBit)),
            ("F6", KeyboardShortcut(keyCode: UInt16(kVK_F6), modifiers: 0))
        ]

        // MARK: - Carbon & AppKit Conversion

        /// 转换为 Carbon RegisterEventHotKey 所需的修饰键掩码
        var carbonModifiers: UInt32 {
            var mask: UInt32 = 0
            if (modifiers & Self.controlBit) != 0 { mask |= UInt32(controlKey) }
            if (modifiers & Self.optionBit) != 0  { mask |= UInt32(optionKey) }
            if (modifiers & Self.shiftBit) != 0   { mask |= UInt32(shiftKey) }
            if (modifiers & Self.commandBit) != 0 { mask |= UInt32(cmdKey) }
            return mask
        }

        /// 将 NSEvent.ModifierFlags 转换为标准化持久化位掩码
        static func normalizedModifiers(from flags: NSEvent.ModifierFlags) -> UInt {
            var result: UInt = 0
            if flags.contains(.control) { result |= controlBit }
            if flags.contains(.option)  { result |= optionBit }
            if flags.contains(.shift)   { result |= shiftBit }
            if flags.contains(.command) { result |= commandBit }
            return result
        }

        /// 将标准化修饰键掩码转为 Apple HIG 标准顺序符号数组
        static func modifierTokens(for modifiers: UInt) -> [String] {
            var tokens: [String] = []
            if (modifiers & controlBit) != 0 { tokens.append("⌃") }
            if (modifiers & optionBit) != 0  { tokens.append("⌥") }
            if (modifiers & shiftBit) != 0   { tokens.append("⇧") }
            if (modifiers & commandBit) != 0 { tokens.append("⌘") }
            return tokens
        }

        /// 用于 UI 键帽渲染的符号数组（例如 ["⌘", "⇧", "X"] 或 ["F6"]）
        var keyTokens: [String] {
            guard isEnabled else { return [] }
            var tokens = Self.modifierTokens(for: modifiers)
            tokens.append(Self.keyLabel(for: keyCode) ?? "Key\(keyCode)")
            return tokens
        }

        /// 紧凑可读字符串（例如 "⌃⌥⌘H" 或 "⌥Space"）
        var displayString: String {
            guard isEnabled else { return "Disabled" }
            return keyTokens.joined()
        }

        // MARK: - Recording & Validation

        enum RecordOutcome: Equatable {
            case recorded(KeyboardShortcut)
            case cleared
            case cancelled
            case ignored
        }

        /// 从按键事件解析录制结果
        static func record(keyCode: UInt16, modifierFlags: NSEvent.ModifierFlags) -> RecordOutcome {
            // 忽略纯修饰键按下
            if isModifierOnlyKey(keyCode) {
                return .ignored
            }

            let normalized = normalizedModifiers(from: modifierFlags)

            // 无修饰键下按 Esc 取消录制
            if keyCode == UInt16(kVK_Escape) && normalized == 0 {
                return .cancelled
            }

            // 无修饰键下按 Delete / ForwardDelete 清空快捷键
            if (keyCode == UInt16(kVK_Delete) || keyCode == UInt16(kVK_ForwardDelete)) && normalized == 0 {
                return .cleared
            }

            // 必须是可识别按键
            guard keyLabel(for: keyCode) != nil else {
                return .ignored
            }

            // F1-F20 允许单独作为一键开关；普通按键需至少包含 ⌃ / ⌥ / ⌘ 之一，避免干扰日常打字
            let primaryModifiers = normalized & (controlBit | optionBit | commandBit)
            guard isFunctionKey(keyCode) || primaryModifiers != 0 else {
                return .ignored
            }

            return .recorded(KeyboardShortcut(keyCode: keyCode, modifiers: normalized, isEnabled: true))
        }

        /// 判断是否为纯修饰键
        static func isModifierOnlyKey(_ keyCode: UInt16) -> Bool {
            switch Int(keyCode) {
            case kVK_Command, kVK_RightCommand,
                 kVK_Shift, kVK_RightShift,
                 kVK_Option, kVK_RightOption,
                 kVK_Control, kVK_RightControl,
                 kVK_CapsLock, kVK_Function:
                return true
            default:
                return false
            }
        }

        /// 判断是否为功能键 F1-F20
        static func isFunctionKey(_ keyCode: UInt16) -> Bool {
            switch Int(keyCode) {
            case kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5,
                 kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
                 kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15,
                 kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20:
                return true
            default:
                return false
            }
        }

        /// Virtual KeyCode 转人类可读键帽文本
        static func keyLabel(for keyCode: UInt16) -> String? {
            switch Int(keyCode) {
            case kVK_ANSI_A: return "A"
            case kVK_ANSI_B: return "B"
            case kVK_ANSI_C: return "C"
            case kVK_ANSI_D: return "D"
            case kVK_ANSI_E: return "E"
            case kVK_ANSI_F: return "F"
            case kVK_ANSI_G: return "G"
            case kVK_ANSI_H: return "H"
            case kVK_ANSI_I: return "I"
            case kVK_ANSI_J: return "J"
            case kVK_ANSI_K: return "K"
            case kVK_ANSI_L: return "L"
            case kVK_ANSI_M: return "M"
            case kVK_ANSI_N: return "N"
            case kVK_ANSI_O: return "O"
            case kVK_ANSI_P: return "P"
            case kVK_ANSI_Q: return "Q"
            case kVK_ANSI_R: return "R"
            case kVK_ANSI_S: return "S"
            case kVK_ANSI_T: return "T"
            case kVK_ANSI_U: return "U"
            case kVK_ANSI_V: return "V"
            case kVK_ANSI_W: return "W"
            case kVK_ANSI_X: return "X"
            case kVK_ANSI_Y: return "Y"
            case kVK_ANSI_Z: return "Z"
            case kVK_ANSI_0: return "0"
            case kVK_ANSI_1: return "1"
            case kVK_ANSI_2: return "2"
            case kVK_ANSI_3: return "3"
            case kVK_ANSI_4: return "4"
            case kVK_ANSI_5: return "5"
            case kVK_ANSI_6: return "6"
            case kVK_ANSI_7: return "7"
            case kVK_ANSI_8: return "8"
            case kVK_ANSI_9: return "9"
            case kVK_ANSI_Grave: return "`"
            case kVK_ANSI_Minus: return "-"
            case kVK_ANSI_Equal: return "="
            case kVK_ANSI_LeftBracket: return "["
            case kVK_ANSI_RightBracket: return "]"
            case kVK_ANSI_Backslash: return "\\"
            case kVK_ANSI_Semicolon: return ";"
            case kVK_ANSI_Quote: return "'"
            case kVK_ANSI_Comma: return ","
            case kVK_ANSI_Period: return "."
            case kVK_ANSI_Slash: return "/"
            case kVK_Space: return "Space"
            case kVK_Tab: return "⇥"
            case kVK_Return: return "↩"
            case kVK_LeftArrow: return "←"
            case kVK_RightArrow: return "→"
            case kVK_UpArrow: return "↑"
            case kVK_DownArrow: return "↓"
            case kVK_Home: return "↖"
            case kVK_End: return "↘"
            case kVK_PageUp: return "⇞"
            case kVK_PageDown: return "⇟"
            case kVK_F1: return "F1"
            case kVK_F2: return "F2"
            case kVK_F3: return "F3"
            case kVK_F4: return "F4"
            case kVK_F5: return "F5"
            case kVK_F6: return "F6"
            case kVK_F7: return "F7"
            case kVK_F8: return "F8"
            case kVK_F9: return "F9"
            case kVK_F10: return "F10"
            case kVK_F11: return "F11"
            case kVK_F12: return "F12"
            case kVK_F13: return "F13"
            case kVK_F14: return "F14"
            case kVK_F15: return "F15"
            case kVK_F16: return "F16"
            case kVK_F17: return "F17"
            case kVK_F18: return "F18"
            case kVK_F19: return "F19"
            case kVK_F20: return "F20"
            case kVK_ANSI_Keypad0: return "Num0"
            case kVK_ANSI_Keypad1: return "Num1"
            case kVK_ANSI_Keypad2: return "Num2"
            case kVK_ANSI_Keypad3: return "Num3"
            case kVK_ANSI_Keypad4: return "Num4"
            case kVK_ANSI_Keypad5: return "Num5"
            case kVK_ANSI_Keypad6: return "Num6"
            case kVK_ANSI_Keypad7: return "Num7"
            case kVK_ANSI_Keypad8: return "Num8"
            case kVK_ANSI_Keypad9: return "Num9"
            default:
                return nil
            }
        }
    }

    // MARK: - Highlight Mode

    /// 高亮交互模式
    enum HighlightMode: String, Codable, CaseIterable, Identifiable {
        case smart = "smart"
        case halo = "halo"
        case frame = "frame"

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .smart: return "Smart"
            case .halo: return "Cursor Halo"
            case .frame: return "Region Frame"
            }
        }

        var shortName: String {
            switch self {
            case .smart: return "Smart"
            case .halo: return "Halo"
            case .frame: return "Frame"
            }
        }

        var subtitle: String {
            switch self {
            case .smart: return "Halo on click, expands to frame on drag"
            case .halo: return "Circular spotlight follows the pointer"
            case .frame: return "Precision rounded box for screen areas"
            }
        }

        var symbolName: String {
            switch self {
            case .smart: return "sparkles.rectangle.stack"
            case .halo: return "record.circle"
            case .frame: return "rectangle.dashed"
            }
        }
    }

    // MARK: - Border Thickness

    /// 边框厚度枚举
    enum BorderThickness: String, Codable, CaseIterable, Identifiable {
        case small = "小"
        case medium = "中"
        case large = "大"

        var id: String { rawValue }

        /// 实际像素值
        var lineWidth: CGFloat {
            switch self {
            case .small: return 3
            case .medium: return 4
            case .large: return 6
            }
        }

        /// 基础光环直径
        var circleSize: CGFloat {
            switch self {
            case .small: return 60
            case .medium: return 80
            case .large: return 100
            }
        }

        var displayName: String {
            switch self {
            case .small: return "Small"
            case .medium: return "Medium"
            case .large: return "Large"
            }
        }

        var shortLabel: String {
            switch self {
            case .small: return "S"
            case .medium: return "M"
            case .large: return "L"
            }
        }

        var pointLabel: String {
            "\(Int(lineWidth)) pt"
        }
    }

    // MARK: - Halo Scale

    /// 光环直径倍率
    enum HaloScale: String, Codable, CaseIterable, Identifiable {
        case compact = "compact"
        case regular = "regular"
        case spacious = "spacious"

        var id: String { rawValue }

        var multiplier: CGFloat {
            switch self {
            case .compact: return 0.78
            case .regular: return 1.0
            case .spacious: return 1.28
            }
        }

        var displayName: String {
            switch self {
            case .compact: return "Compact"
            case .regular: return "Regular"
            case .spacious: return "Large"
            }
        }
    }

    // MARK: - Fade Speed

    /// 松开鼠标后的淡出时长档位
    enum FadeSpeed: String, Codable, CaseIterable, Identifiable {
        case snappy = "snappy"
        case balanced = "balanced"
        case lingering = "lingering"

        var id: String { rawValue }

        var duration: TimeInterval {
            switch self {
            case .snappy: return 0.18
            case .balanced: return 0.40
            case .lingering: return 0.82
            }
        }

        var displayName: String {
            switch self {
            case .snappy: return "Snappy"
            case .balanced: return "Smooth"
            case .lingering: return "Lingering"
            }
        }

        var durationLabel: String {
            switch self {
            case .snappy: return "0.18s"
            case .balanced: return "0.4s"
            case .lingering: return "0.8s"
            }
        }
    }

    // MARK: - Color Theme

    /// 颜色主题枚举（8 款精选高对比度渐变主题）
    enum ColorTheme: String, Codable, CaseIterable, Identifiable {
        case rainbow = "彩虹渐变"
        case blue = "蓝色主题"
        case green = "绿色主题"
        case red = "红色主题"
        case purple = "紫色主题"
        case sunset = "日落流光"
        case aurora = "极光青紫"
        case gold = "流金琥珀"

        var id: String { rawValue }

        /// 主题图标（保留兼容）
        var icon: String {
            switch self {
            case .rainbow: return "🌈"
            case .blue: return "🔵"
            case .green: return "💚"
            case .red: return "🔴"
            case .purple: return "🟣"
            case .sunset: return "🌅"
            case .aurora: return "💠"
            case .gold: return "✨"
            }
        }

        /// 英文显示名（不影响存储的 rawValue）
        var displayName: String {
            switch self {
            case .rainbow: return "Rainbow"
            case .blue: return "Blue"
            case .green: return "Green"
            case .red: return "Red"
            case .purple: return "Purple"
            case .sunset: return "Sunset"
            case .aurora: return "Aurora"
            case .gold: return "Solar Gold"
            }
        }

        /// 主题视觉描述
        var subtitle: String {
            switch self {
            case .rainbow: return "Spectrum"
            case .blue: return "Ocean"
            case .green: return "Emerald"
            case .red: return "Coral"
            case .purple: return "Nebula"
            case .sunset: return "Dusk"
            case .aurora: return "Cyber"
            case .gold: return "Amber"
            }
        }

        /// RGB 色值元组列表（首尾闭合，保证圆锥渐变无缝衔接）
        private var rgbStops: [(CGFloat, CGFloat, CGFloat)] {
            switch self {
            case .rainbow:
                return [
                    (1.00, 0.56, 0.16),
                    (1.00, 0.84, 0.18),
                    (0.24, 0.90, 0.52),
                    (0.14, 0.82, 0.98),
                    (0.32, 0.54, 1.00),
                    (0.76, 0.44, 1.00),
                    (1.00, 0.44, 0.58),
                    (1.00, 0.56, 0.16)
                ]
            case .blue:
                return [
                    (0.05, 0.52, 1.00),
                    (0.12, 0.74, 1.00),
                    (0.38, 0.88, 1.00),
                    (0.18, 0.62, 1.00),
                    (0.05, 0.52, 1.00)
                ]
            case .green:
                return [
                    (0.06, 0.82, 0.46),
                    (0.24, 0.94, 0.58),
                    (0.45, 0.98, 0.72),
                    (0.12, 0.86, 0.64),
                    (0.06, 0.82, 0.46)
                ]
            case .red:
                return [
                    (1.00, 0.38, 0.42),
                    (1.00, 0.58, 0.44),
                    (1.00, 0.72, 0.52),
                    (1.00, 0.46, 0.56),
                    (1.00, 0.38, 0.42)
                ]
            case .purple:
                return [
                    (0.68, 0.38, 1.00),
                    (0.84, 0.46, 1.00),
                    (0.52, 0.48, 1.00),
                    (0.76, 0.54, 1.00),
                    (0.68, 0.38, 1.00)
                ]
            case .sunset:
                return [
                    (1.00, 0.42, 0.36),
                    (1.00, 0.66, 0.22),
                    (0.98, 0.34, 0.66),
                    (0.72, 0.32, 0.96),
                    (1.00, 0.42, 0.36)
                ]
            case .aurora:
                return [
                    (0.08, 0.92, 0.82),
                    (0.18, 0.72, 1.00),
                    (0.48, 0.42, 1.00),
                    (0.22, 0.96, 0.66),
                    (0.08, 0.92, 0.82)
                ]
            case .gold:
                return [
                    (1.00, 0.78, 0.22),
                    (1.00, 0.92, 0.56),
                    (1.00, 0.62, 0.18),
                    (0.98, 0.84, 0.38),
                    (1.00, 0.78, 0.22)
                ]
            }
        }

        /// SwiftUI 渐变颜色数组
        var colors: [Color] {
            rgbStops.map { Color(red: $0.0, green: $0.1, blue: $0.2) }
        }

        /// Core Animation 预转换 sRGB CGColor 数组（零运行时桥接开销）
        var cgColors: [CGColor] {
            rgbStops.map { CGColor(srgbRed: $0.0, green: $0.1, blue: $0.2, alpha: 1.0) }
        }

        /// 主题代表色（用于外发光与微弱背景着色）
        var primaryCGColor: CGColor {
            let first = rgbStops[0]
            return CGColor(srgbRed: first.0, green: first.1, blue: first.2, alpha: 1.0)
        }

        /// SwiftUI 主题代表强调色
        var accentColor: Color {
            let first = rgbStops[0]
            return Color(red: first.0, green: first.1, blue: first.2)
        }
    }

    // MARK: - Default Settings

    /// 默认设置
    static let `default` = HighlightSettings()
}
