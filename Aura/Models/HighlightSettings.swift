import SwiftUI
import AppKit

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
        showSettingsOnLaunch: Bool = false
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
