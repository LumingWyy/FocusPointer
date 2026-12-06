import SwiftUI

/// 现代化 macOS 控制中心风格菜单栏面板
/// 支持一键启停、模式快切、主题快选、光标闪现定位与权限引导
struct MenuBarView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var highlightManager: HighlightManager

    var body: some View {
        MenuBarContentView(
            appState: appState,
            highlightManager: highlightManager,
            settingsManager: appState.settingsManager
        )
    }
}

// MARK: - Inner Content View (Observes SettingsManager Directly)

private struct MenuBarContentView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var highlightManager: HighlightManager
    @ObservedObject var settingsManager: SettingsManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerSection

            if !appState.isAccessibilityTrusted {
                permissionBanner
            }

            Divider()
                .opacity(0.5)

            modeQuickPicker

            themeQuickStrip

            thicknessQuickPicker

            Divider()
                .opacity(0.5)

            footerActions
        }
        .padding(14)
        .frame(width: 316)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(colors: settingsManager.settings.colorTheme.colors),
                            center: .center
                        )
                    )
                    .frame(width: 30, height: 30)
                    .opacity(highlightManager.isEnabled ? 0.22 : 0.08)

                Circle()
                    .strokeBorder(
                        AngularGradient(
                            gradient: Gradient(colors: settingsManager.settings.colorTheme.colors),
                            center: .center
                        ),
                        lineWidth: 2.5
                    )
                    .frame(width: 24, height: 24)
                    .opacity(highlightManager.isEnabled ? 1.0 : 0.35)

                Circle()
                    .fill(Color.primary.opacity(highlightManager.isEnabled ? 0.9 : 0.3))
                    .frame(width: 5, height: 5)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("Aura")
                        .font(.system(size: 14, weight: .semibold))

                    Text("⌃⌥⌘H")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                }

                HStack(spacing: 5) {
                    Circle()
                        .fill(highlightManager.isEnabled ? Color.green : Color.secondary.opacity(0.5))
                        .frame(width: 6, height: 6)

                    Text(
                        highlightManager.isEnabled
                            ? "Active • \(settingsManager.settings.highlightMode.displayName)"
                            : "Paused"
                    )
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Toggle(
                "",
                isOn: Binding(
                    get: { highlightManager.isEnabled },
                    set: { highlightManager.isEnabled = $0 }
                )
            )
            .labelsHidden()
            .toggleStyle(.switch)
            .controlSize(.small)
            .accessibilityLabel("Enable Highlight")
        }
    }

    // MARK: - Permission Warning

    private var permissionBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.shield.fill")
                .foregroundStyle(.orange)
                .font(.system(size: 15))

            VStack(alignment: .leading, spacing: 1) {
                Text("Accessibility Needed")
                    .font(.system(size: 11, weight: .semibold))
                Text("Required to follow global clicks")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Grant") {
                appState.requestAccessibilityPermission()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .controlSize(.small)
        }
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(Color.orange.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.orange.opacity(0.28), lineWidth: 1)
                )
        )
    }

    // MARK: - Quick Mode Picker

    private var modeQuickPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("MODE")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 6) {
                ForEach(HighlightSettings.HighlightMode.allCases) { mode in
                    let selected = settingsManager.settings.highlightMode == mode
                    Button {
                        settingsManager.settings.highlightMode = mode
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: mode.symbolName)
                                .font(.system(size: 11, weight: .medium))
                            Text(mode.shortName)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(selected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(
                                    selected ? Color.accentColor.opacity(0.75) : Color.clear,
                                    lineWidth: 1
                                )
                        )
                        .foregroundStyle(selected ? Color.accentColor : Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Quick Theme Strip

    private var themeQuickStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("THEME")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(settingsManager.settings.colorTheme.displayName)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                ForEach(HighlightSettings.ColorTheme.allCases) { theme in
                    let isSelected = settingsManager.settings.colorTheme == theme
                    Button {
                        settingsManager.settings.colorTheme = theme
                    } label: {
                        ZStack {
                            Circle()
                                .strokeBorder(
                                    AngularGradient(
                                        gradient: Gradient(colors: theme.colors),
                                        center: .center
                                    ),
                                    lineWidth: isSelected ? 3.5 : 2.5
                                )
                                .frame(width: 24, height: 24)

                            if isSelected {
                                Circle()
                                    .fill(theme.accentColor)
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(isSelected ? theme.accentColor.opacity(0.14) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                    .help(theme.displayName)
                    .accessibilityLabel(theme.displayName)
                }
            }
        }
    }

    // MARK: - Quick Thickness Picker

    private var thicknessQuickPicker: some View {
        HStack {
            Text("STROKE")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)

            Spacer()

            Picker("Border Thickness", selection: $settingsManager.settings.borderThickness) {
                ForEach(HighlightSettings.BorderThickness.allCases) { item in
                    Text("\(item.displayName) (\(item.pointLabel))")
                        .tag(item)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
            .frame(width: 206)
        }
    }

    // MARK: - Footer Actions

    private var footerActions: some View {
        HStack(spacing: 6) {
            MenuActionButton(
                title: "Locate",
                symbol: "scope",
                shortcut: "⌃⌥⌘F"
            ) {
                appState.flashCursorSpotlight()
            }

            MenuActionButton(
                title: "Settings…",
                symbol: "slider.horizontal.3",
                shortcut: "⌘,"
            ) {
                appState.showSettings()
            }

            Spacer(minLength: 4)

            Button {
                appState.quitApplication()
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.primary.opacity(0.06))
                    )
            }
            .buttonStyle(.plain)
            .help("Quit Aura")
            .accessibilityLabel("Quit Aura")
        }
    }
}

// MARK: - Compact Menu Action Button

private struct MenuActionButton: View {
    let title: String
    let symbol: String
    var shortcut: String? = nil
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .medium))
                Text(title)
                    .font(.system(size: 11.5, weight: .medium))
                if let shortcut = shortcut {
                    Text(shortcut)
                        .font(.system(size: 9.5, weight: .regular, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(isHovered ? 0.10 : 0.05))
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Preview

#if DEBUG
struct MenuBarView_Previews: PreviewProvider {
    static var previews: some View {
        MenuBarView(
            appState: AppState.shared,
            highlightManager: AppState.shared.highlightManager
        )
    }
}
#endif
