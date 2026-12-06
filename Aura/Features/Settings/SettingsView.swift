import SwiftUI
import AppKit

/// Aura 偏好设置与实时交互预览面板
/// 严格遵循 Apple Human Interface Guidelines，自动适配浅色/深色外观与减少动态效果
struct SettingsView: View {
    @ObservedObject var settingsManager: SettingsManager
    var appState: AppState? = nil
    var onClose: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var previewDarkBackdrop = true
    @State private var showResetConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
                .padding(.top, 28)
                .padding(.horizontal, 24)
                .padding(.bottom, 14)

            Divider()
                .opacity(0.6)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 18) {
                    interactivePreviewCard

                    modeSectionCard

                    colorThemeSectionCard

                    appearanceTuningCard

                    behaviorAndShortcutsCard
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
            }

            Divider()
                .opacity(0.6)

            footerBar
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
        }
        .frame(minWidth: 540, idealWidth: 580, minHeight: 620, idealHeight: 700)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                settingsManager.settings.colorTheme.accentColor.opacity(0.22),
                                Color.primary.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                    )

                Circle()
                    .strokeBorder(
                        AngularGradient(
                            gradient: Gradient(colors: settingsManager.settings.colorTheme.colors),
                            center: .center
                        ),
                        lineWidth: 3.5
                    )
                    .frame(width: 26, height: 26)

                Circle()
                    .fill(Color.primary)
                    .frame(width: 6, height: 6)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text("Aura")
                        .font(.system(size: 19, weight: .bold))

                    Text("v1.2")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }

                Text("Precision Presentation Pointer & Region Highlighter")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            permissionStatusPill
        }
    }

    @ViewBuilder
    private var permissionStatusPill: some View {
        let trusted = appState?.isAccessibilityTrusted ?? AXIsProcessTrusted()
        if trusted {
            HStack(spacing: 5) {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundStyle(.green)
                    .font(.system(size: 12))
                Text("Accessibility Ready")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(Color.green.opacity(0.10))
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.green.opacity(0.25), lineWidth: 1)
                    )
            )
        } else {
            Button {
                if let appState = appState {
                    appState.requestAccessibilityPermission()
                } else if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                    NSWorkspace.shared.open(url)
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .foregroundStyle(.orange)
                        .font(.system(size: 12))
                    Text("Grant Accessibility")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.orange.opacity(0.15))
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.orange.opacity(0.35), lineWidth: 1)
                        )
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Interactive Live Preview Card

    private var interactivePreviewCard: some View {
        SettingsCardContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Interactive Stage", systemImage: "sparkles.tv")
                        .font(.system(size: 13, weight: .semibold))

                    Text("Click or drag inside canvas")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)

                    Spacer()

                    HStack(spacing: 4) {
                        BackdropChip(
                            title: "Dark",
                            symbol: "moon.fill",
                            isSelected: previewDarkBackdrop
                        ) {
                            previewDarkBackdrop = true
                        }

                        BackdropChip(
                            title: "Light",
                            symbol: "sun.max.fill",
                            isSelected: !previewDarkBackdrop
                        ) {
                            previewDarkBackdrop = false
                        }
                    }
                }

                InteractiveStageCanvas(
                    settings: settingsManager.settings,
                    isDarkBackdrop: previewDarkBackdrop,
                    reduceMotion: reduceMotion
                )
                .frame(height: 164)
            }
        }
    }

    // MARK: - Highlight Mode Card

    private var modeSectionCard: some View {
        SettingsCardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "Highlight Mode", symbol: "cursorarrow.motionlines")

                HStack(spacing: 10) {
                    ForEach(HighlightSettings.HighlightMode.allCases) { mode in
                        let selected = settingsManager.settings.highlightMode == mode
                        Button {
                            settingsManager.settings.highlightMode = mode
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Image(systemName: mode.symbolName)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(selected ? Color.accentColor : Color.secondary)

                                    Spacer()

                                    if selected {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Color.accentColor)
                                    }
                                }

                                Text(mode.displayName)
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(.primary)

                                Text(mode.subtitle)
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(selected ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(
                                        selected ? Color.accentColor : Color.primary.opacity(0.08),
                                        lineWidth: selected ? 1.5 : 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(mode.displayName): \(mode.subtitle)")
                    }
                }
            }
        }
    }

    // MARK: - Color Theme Section Card

    private var colorThemeSectionCard: some View {
        SettingsCardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionTitle(title: "Color Theme", symbol: "paintpalette")
                    Spacer()
                    Text("\(settingsManager.settings.colorTheme.displayName) • \(settingsManager.settings.colorTheme.subtitle)")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                }

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                    spacing: 10
                ) {
                    ForEach(HighlightSettings.ColorTheme.allCases) { theme in
                        ThemeSwatchCard(
                            theme: theme,
                            isSelected: settingsManager.settings.colorTheme == theme
                        ) {
                            settingsManager.settings.colorTheme = theme
                        }
                    }
                }
            }
        }
    }

    // MARK: - Appearance Tuning Card

    private var appearanceTuningCard: some View {
        SettingsCardContainer {
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(title: "Appearance & Optics", symbol: "slider.horizontal.below.rectangle")

                SettingControlRow(title: "Border Thickness", subtitle: "Stroke weight of ring & frame") {
                    Picker("Border Thickness", selection: $settingsManager.settings.borderThickness) {
                        ForEach(HighlightSettings.BorderThickness.allCases) { item in
                            Text("\(item.displayName) · \(item.pointLabel)")
                                .tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 240)
                }

                Divider().opacity(0.4)

                SettingControlRow(title: "Halo Diameter", subtitle: "Spotlight ring size around cursor") {
                    Picker("Halo Diameter", selection: $settingsManager.settings.haloScale) {
                        ForEach(HighlightSettings.HaloScale.allCases) { scale in
                            Text(scale.displayName)
                                .tag(scale)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 240)
                }

                Divider().opacity(0.4)

                SettingControlRow(title: "Fade-Out Speed", subtitle: "Release transition timing") {
                    Picker("Fade-Out Speed", selection: $settingsManager.settings.fadeSpeed) {
                        ForEach(HighlightSettings.FadeSpeed.allCases) { speed in
                            Text("\(speed.displayName) (\(speed.durationLabel))")
                                .tag(speed)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 260)
                }

                Divider().opacity(0.4)

                SettingControlRow(
                    title: "Outer Glow",
                    subtitle: "Soft ambient bloom (\(Int(settingsManager.settings.glowIntensity * 100))%)"
                ) {
                    Slider(value: $settingsManager.settings.glowIntensity, in: 0.0...1.0)
                        .frame(width: 200)
                }

                Divider().opacity(0.4)

                SettingControlRow(
                    title: "Spotlight Tint",
                    subtitle: "Subtle inner area fill (\(Int(settingsManager.settings.fillOpacity * 100))%)"
                ) {
                    Slider(value: $settingsManager.settings.fillOpacity, in: 0.0...0.20)
                        .frame(width: 200)
                }
            }
        }
    }

    // MARK: - Behavior & Shortcuts Card

    private var behaviorAndShortcutsCard: some View {
        SettingsCardContainer {
            VStack(alignment: .leading, spacing: 13) {
                SectionTitle(title: "Motion, Input & Shortcuts", symbol: "command")

                ToggleRow(
                    title: "Dynamic Gradient Rotation",
                    subtitle: "Smooth GPU-driven color flow while holding click",
                    isOn: $settingsManager.settings.animateGradient
                )

                Divider().opacity(0.4)

                ToggleRow(
                    title: "Click Pulse Ripple",
                    subtitle: "Subtle expanding ring at initial mouse-down point",
                    isOn: $settingsManager.settings.showClickRipple
                )

                Divider().opacity(0.4)

                ToggleRow(
                    title: "Highlight Right-Click",
                    subtitle: "Trigger spotlight on secondary mouse button as well",
                    isOn: $settingsManager.settings.highlightRightClick
                )

                Divider().opacity(0.4)

                ToggleRow(
                    title: "Open Settings on Launch",
                    subtitle: "Show this window automatically when Aura starts",
                    isOn: $settingsManager.settings.showSettingsOnLaunch
                )

                Divider().opacity(0.4)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Global Keyboard Shortcuts")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 12) {
                        ShortcutBadgeItem(label: "Toggle", keys: ["⌃", "⌥", "⌘", "H"])
                        ShortcutBadgeItem(label: "Locate Cursor", keys: ["⌃", "⌥", "⌘", "F"])
                        ShortcutBadgeItem(label: "Settings", keys: ["⌃", "⌥", "⌘", ","])
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    // MARK: - Footer Bar

    private var footerBar: some View {
        HStack {
            Button {
                settingsManager.resetToDefault()
                showResetConfirmation = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                    showResetConfirmation = false
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: showResetConfirmation ? "checkmark.circle.fill" : "arrow.counterclockwise")
                        .foregroundStyle(showResetConfirmation ? .green : .secondary)
                    Text(showResetConfirmation ? "Restored Defaults" : "Reset to Defaults")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(showResetConfirmation ? .green : .secondary)
            }
            .buttonStyle(.plain)

            Spacer()

            if let appState = appState {
                Button {
                    appState.flashCursorSpotlight()
                } label: {
                    Label("Test on Screen", systemImage: "scope")
                        .font(.system(size: 12, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }

            Button("Done") {
                if let onClose = onClose {
                    onClose()
                } else {
                    dismiss()
                    NSApp.keyWindow?.close()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .keyboardShortcut(.defaultAction)
        }
    }
}

// MARK: - Interactive Stage Canvas

private struct InteractiveStageCanvas: View {
    let settings: HighlightSettings
    let isDarkBackdrop: Bool
    let reduceMotion: Bool

    @State private var dragStart: CGPoint? = nil
    @State private var dragCurrent: CGPoint? = nil
    @State private var isFadingOut = false
    @State private var stageOpacity: Double = 1.0
    @State private var fadeToken: Int = 0

    var body: some View {
        let shouldAnimate = settings.animateGradient && !reduceMotion

        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !shouldAnimate)) { context in
            let angle: Double = shouldAnimate
                ? (context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2.4) / 2.4) * 360.0
                : 35.0

            GeometryReader { proxy in
                ZStack {
                    stageBackdrop

                    mockSlideContent

                    highlightPreviewOverlay(in: proxy.size, angle: angle)
                }
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                )
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            fadeToken &+= 1
                            isFadingOut = false
                            stageOpacity = 1.0
                            let clampedStart = clamp(value.startLocation, in: proxy.size)
                            let clampedCurr = clamp(value.location, in: proxy.size)
                            if dragStart == nil {
                                dragStart = clampedStart
                            }
                            dragCurrent = clampedCurr
                        }
                        .onEnded { _ in
                            let currentToken = fadeToken
                            let duration = reduceMotion ? 0.08 : settings.fadeSpeed.duration
                            isFadingOut = true
                            withAnimation(.easeOut(duration: duration)) {
                                stageOpacity = 0.0
                            }
                            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                                guard fadeToken == currentToken else { return }
                                dragStart = nil
                                dragCurrent = nil
                                isFadingOut = false
                                stageOpacity = 1.0
                            }
                        }
                )
            }
        }
    }

    private var stageBackdrop: some View {
        LinearGradient(
            colors: isDarkBackdrop
                ? [Color(red: 0.09, green: 0.10, blue: 0.14), Color(red: 0.13, green: 0.15, blue: 0.20)]
                : [Color(red: 0.97, green: 0.98, blue: 0.99), Color(red: 0.92, green: 0.94, blue: 0.97)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var mockSlideContent: some View {
        let fg = isDarkBackdrop ? Color.white : Color.black
        return HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    Circle().fill(Color.red.opacity(0.75)).frame(width: 7, height: 7)
                    Circle().fill(Color.yellow.opacity(0.75)).frame(width: 7, height: 7)
                    Circle().fill(Color.green.opacity(0.75)).frame(width: 7, height: 7)
                }
                RoundedRectangle(cornerRadius: 3)
                    .fill(fg.opacity(0.22))
                    .frame(width: 110, height: 9)
                RoundedRectangle(cornerRadius: 3)
                    .fill(fg.opacity(0.12))
                    .frame(width: 155, height: 7)
                RoundedRectangle(cornerRadius: 3)
                    .fill(fg.opacity(0.12))
                    .frame(width: 130, height: 7)
                RoundedRectangle(cornerRadius: 6)
                    .fill(fg.opacity(0.08))
                    .frame(width: 90, height: 24)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 8) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(fg.opacity(0.07))
                    .frame(width: 120, height: 68)
                RoundedRectangle(cornerRadius: 3)
                    .fill(fg.opacity(0.14))
                    .frame(width: 88, height: 7)
            }
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 18)
    }

    @ViewBuilder
    private func highlightPreviewOverlay(in size: CGSize, angle: Double) -> some View {
        let gradient = AngularGradient(
            gradient: Gradient(colors: settings.colorTheme.colors),
            center: .center,
            startAngle: .degrees(angle),
            endAngle: .degrees(angle + 360.0)
        )
        let lineWidth = settings.borderThickness.lineWidth
        let haloSize = min(settings.effectiveHaloDiameter * 0.85, 110)

        if let start = dragStart, let current = dragCurrent {
            let dist = hypot(current.x - start.x, current.y - start.y)
            let useCircle: Bool = {
                switch settings.highlightMode {
                case .halo: return true
                case .frame: return false
                case .smart: return dist < 8.0
                }
            }()

            if useCircle {
                Circle()
                    .fill(settings.colorTheme.accentColor.opacity(settings.fillOpacity))
                    .frame(width: haloSize, height: haloSize)
                    .overlay(
                        Circle()
                            .strokeBorder(gradient, lineWidth: lineWidth)
                    )
                    .shadow(
                        color: settings.colorTheme.accentColor.opacity(settings.glowIntensity * 0.55),
                        radius: 8
                    )
                    .position(current)
                    .opacity(stageOpacity)
            } else {
                let w = max(abs(current.x - start.x), 26)
                let h = max(abs(current.y - start.y), 26)
                let midX = abs(current.x - start.x) < 26 ? (start.x + current.x) / 2 : (min(start.x, current.x) + w / 2)
                let midY = abs(current.y - start.y) < 26 ? (start.y + current.y) / 2 : (min(start.y, current.y) + h / 2)

                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(settings.colorTheme.accentColor.opacity(settings.fillOpacity))
                    .frame(width: w, height: h)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(gradient, lineWidth: lineWidth)
                    )
                    .shadow(
                        color: settings.colorTheme.accentColor.opacity(settings.glowIntensity * 0.55),
                        radius: 8
                    )
                    .position(x: midX, y: midY)
                    .opacity(stageOpacity)
            }
        } else {
            // 默认静态/旋转展示态
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            if settings.highlightMode == .halo {
                Circle()
                    .fill(settings.colorTheme.accentColor.opacity(settings.fillOpacity))
                    .frame(width: haloSize, height: haloSize)
                    .overlay(
                        Circle()
                            .strokeBorder(gradient, lineWidth: lineWidth)
                    )
                    .shadow(
                        color: settings.colorTheme.accentColor.opacity(settings.glowIntensity * 0.55),
                        radius: 8
                    )
                    .position(center)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(settings.colorTheme.accentColor.opacity(settings.fillOpacity))
                    .frame(width: 196, height: 86)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(gradient, lineWidth: lineWidth)
                    )
                    .shadow(
                        color: settings.colorTheme.accentColor.opacity(settings.glowIntensity * 0.55),
                        radius: 9
                    )
                    .position(center)
            }
        }
    }

    private func clamp(_ point: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(
            x: min(max(point.x, 12), size.width - 12),
            y: min(max(point.y, 12), size.height - 12)
        )
    }
}

// MARK: - Reusable Subcomponents

private struct SettingsCardContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(nsColor: .controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
            )
    }
}

private struct SectionTitle: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.primary)
    }
}

private struct BackdropChip: View {
    let title: String
    let symbol: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 10.5, weight: .medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(
                Capsule()
                    .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
            )
            .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
        }
        .buttonStyle(.plain)
    }
}

private struct ThemeSwatchCard: View {
    let theme: HighlightSettings.ColorTheme
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(theme.accentColor.opacity(0.10))
                        .frame(width: 38, height: 38)

                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(
                            AngularGradient(
                                gradient: Gradient(colors: theme.colors),
                                center: .center
                            ),
                            lineWidth: 3.5
                        )
                        .frame(width: 36, height: 36)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.accentColor)
                            .background(Circle().fill(Color(nsColor: .controlBackgroundColor)))
                            .offset(x: 15, y: -15)
                    }
                }

                VStack(spacing: 1) {
                    Text(theme.displayName)
                        .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                        .foregroundStyle(.primary)

                    Text(theme.subtitle)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 6)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        isSelected
                            ? Color.accentColor.opacity(0.10)
                            : (isHovered ? Color.primary.opacity(0.04) : Color.primary.opacity(0.02))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor : Color.primary.opacity(0.08),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel("\(theme.displayName) theme")
    }
}

private struct SettingControlRow<Control: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let control: Control

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            control
        }
    }
}

private struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
    }
}

private struct ShortcutBadgeItem: View {
    let label: String
    let keys: [String]

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            HStack(spacing: 2) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .frame(minWidth: 18, minHeight: 18)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.07))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
                                )
                        )
                }
            }
        }
    }
}

// MARK: - Preview

#if DEBUG
struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView(settingsManager: SettingsManager())
    }
}
#endif
