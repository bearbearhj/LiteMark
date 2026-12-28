import SwiftUI
import AppKit

private enum SettingsTab: String, CaseIterable, Identifiable {
    case appearance
    case editor

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appearance: return L10n.tr("settings.tab.appearance")
        case .editor: return L10n.tr("settings.tab.editor")
        }
    }
}

/// 独立设置小窗口视图（双 Tab + 底部固定关于卡片）
struct SettingsWindowView: View {
    @ObservedObject var settings: EditorSettings = .shared
    @ObservedObject var l10n: L10n = .shared
    @State private var selectedTab: SettingsTab = .appearance
    @State private var selectedFormats: Set<SupportedFileFormat> = Set(SupportedFileFormat.allCases.filter { $0.isSystemDefaultToLiteMark })
    @State private var defaultAppStatus: String?

    private var appVersion: String {
        let ver = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.2"
        return "v\(ver)"
    }

    var body: some View {
        ZStack {
            let palette = settings.themePalette
            LinearGradient(
                colors: palette.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [palette.primaryGlow, .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [palette.secondaryGlow, .clear],
                center: .bottomTrailing,
                startRadius: 10,
                endRadius: 380
            )
            .ignoresSafeArea()

            VStack(spacing: 12) {
                // 顶部居中分段 Tab 切换（紧贴红绿灯下方，消除多余留白）
                HStack(spacing: 4) {
                    ForEach(SettingsTab.allCases) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                selectedTab = tab
                            }
                        } label: {
                            Text(tab.title)
                                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                                .foregroundColor(isSelected ? .white : .white.opacity(0.68))
                                .padding(.horizontal, 18)
                                .padding(.vertical, 5.5)
                                .background(
                                    Group {
                                        if isSelected {
                                            LinearGradient(
                                                colors: [Color(red: 0.25, green: 0.65, blue: 1.0), Color(red: 0.45, green: 0.40, blue: 0.98)],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        } else {
                                            Color.clear
                                        }
                                    }
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Color.white.opacity(0.06))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))

                // 中部 Tab 内容区（紧凑贴合，不留多余空白）
                Group {
                    switch selectedTab {
                    case .appearance:
                        appearanceTab
                    case .editor:
                        editorTab
                    }
                }
                .frame(maxWidth: .infinity, alignment: .top)

                // 底部固定：版本信息与 GitHub 项目链接（不随 Tab 切换）
                aboutFooterCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .preferredColorScheme(.dark)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - 1. 外观与语言
    private var appearanceTab: some View {
        glassCard {
            VStack(alignment: .leading, spacing: 12) {
                settingRow(L10n.tr("settings.darkMode")) {
                    Toggle("", isOn: $settings.isDarkMode)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                }

                Divider().overlay(Color.white.opacity(0.08))

                settingRow(L10n.tr("settings.language")) {
                    HStack(spacing: 6) {
                        ForEach(AppLanguage.allCases) { lang in
                            let isSelected = l10n.currentLanguage == lang
                            let shortTitle: String = {
                                switch lang {
                                case .system: return L10n.tr("lang.system")
                                case .en: return "EN"
                                case .zhHans: return "简中"
                                case .zhHant: return "繁中"
                                }
                            }()
                            Button {
                                l10n.currentLanguage = lang
                            } label: {
                                Text(shortTitle)
                                    .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                                    .lineLimit(1)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.white.opacity(isSelected ? 0.16 : 0.05))
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule()
                                            .stroke(isSelected ? Color(red: 0.35, green: 0.72, blue: 1.0) : Color.white.opacity(0.12), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                settingRow(L10n.tr("settings.theme")) {
                    HStack(spacing: 6) {
                        ForEach(ThemePalette.allCases) { p in
                            let isSelected = settings.themePalette == p
                            Button {
                                settings.themePalette = p
                            } label: {
                                HStack(spacing: 5) {
                                    Circle()
                                        .fill(p.previewDot)
                                        .frame(width: 7, height: 7)
                                    Text(p.localizedName)
                                        .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                                        .lineLimit(1)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Color.white.opacity(isSelected ? 0.16 : 0.05))
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(isSelected ? p.previewDot : Color.white.opacity(0.12), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Divider().overlay(Color.white.opacity(0.08))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(L10n.tr("settings.opacity"))
                        Spacer()
                        Text("\(Int(settings.windowOpacity * 100))%")
                            .foregroundColor(.white.opacity(0.6))
                            .monospacedDigit()
                    }
                    Slider(value: $settings.windowOpacity, in: 0.10...1.00)
                        .tint(Color(red: 0.25, green: 0.65, blue: 1.0))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(L10n.tr("settings.fontSize"))
                        Spacer()
                        Text("\(Int(settings.fontSize)) pt")
                            .foregroundColor(.white.opacity(0.6))
                            .monospacedDigit()
                    }
                    Slider(value: $settings.fontSize, in: 10...28, step: 1)
                        .tint(Color(red: 0.25, green: 0.65, blue: 1.0))
                }
            }
            .font(.system(size: 12.5))
            .foregroundColor(.white.opacity(0.88))
        }
    }

    // MARK: - 2. 编辑器与默认关联（合并展示）
    private var editorTab: some View {
        VStack(spacing: 10) {
            glassCard {
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 9) {
                    GridRow {
                        Toggle(L10n.tr("settings.lineNumbers"), isOn: $settings.showLineNumbers)
                        Toggle(L10n.tr("settings.wordWrap"), isOn: $settings.wordWrap)
                    }
                    GridRow {
                        Toggle(L10n.tr("settings.autoPair"), isOn: $settings.autoPair)
                        Toggle(L10n.tr("settings.statusBar"), isOn: $settings.showStatusBar)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.88))
            }

            glassCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.tr("settings.defaultAppsTitle"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 8) {
                        ForEach(SupportedFileFormat.allCases) { fmt in
                            let isChecked = selectedFormats.contains(fmt)
                            Button {
                                if isChecked {
                                    selectedFormats.remove(fmt)
                                } else {
                                    selectedFormats.insert(fmt)
                                }
                            } label: {
                                HStack(spacing: 7) {
                                    Image(systemName: isChecked ? "checkmark.square.fill" : "square")
                                        .font(.system(size: 13))
                                        .foregroundColor(isChecked ? Color(red: 0.35, green: 0.72, blue: 1.0) : .white.opacity(0.45))
                                    Text(fmt.rawValue)
                                        .font(.system(size: 11.5))
                                        .foregroundColor(.white.opacity(0.88))
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            let targets = Array(selectedFormats)
                            DefaultAppHelper.applyDefaultFormats(targets) { count, errors in
                                refreshSystemAssociations()
                                defaultAppStatus = errors.isEmpty
                                    ? L10n.tr("settings.defaultSuccess", count)
                                    : L10n.tr("settings.defaultPartial", count)
                            }
                        } label: {
                            Text(L10n.tr("settings.applySelected"))
                                .font(.system(size: 11.5, weight: .medium))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(Color.white.opacity(0.08))
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedFormats.isEmpty)

                        Button {
                            selectedFormats = Set(SupportedFileFormat.allCases)
                            DefaultAppHelper.applyDefaultFormats(SupportedFileFormat.allCases) { count, errors in
                                refreshSystemAssociations()
                                defaultAppStatus = errors.isEmpty
                                ? L10n.tr("settings.defaultSuccess", count)
                                : L10n.tr("settings.defaultPartial", count)
                            }
                        } label: {
                            Text(L10n.tr("settings.setDefaultAll"))
                                .font(.system(size: 11.5, weight: .semibold))
                                .lineLimit(1)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    LinearGradient(
                                        colors: [Color(red: 0.22, green: 0.68, blue: 1.0), Color(red: 0.46, green: 0.38, blue: 0.98)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    if let status = defaultAppStatus {
                        Text(status)
                            .font(.system(size: 10.5))
                            .foregroundColor(Color(red: 0.45, green: 0.85, blue: 0.95))
                    }
                }
            }
            .onAppear {
                refreshSystemAssociations()
            }
        }
    }

    private func refreshSystemAssociations() {
        selectedFormats = Set(SupportedFileFormat.allCases.filter { $0.isSystemDefaultToLiteMark })
    }

    // MARK: - 底部固定：版本信息与 GitHub 链接
    private var aboutFooterCard: some View {
        glassCard {
            VStack(spacing: 8) {
                projectRow(
                    name: "LiteMark",
                    badge: appVersion,
                    urlText: "github.com/bearbearhj/LiteMark",
                    url: "https://github.com/bearbearhj/LiteMark",
                    accent: true
                )
                Divider().overlay(Color.white.opacity(0.08))
                projectRow(
                    name: "LiteNetBox",
                    badge: nil,
                    urlText: "github.com/bearbearhj/LiteNetBox",
                    url: "https://github.com/bearbearhj/LiteNetBox",
                    accent: false
                )
            }
        }
    }

    private func settingRow<Content: View>(_ title: String, @ViewBuilder control: () -> Content) -> some View {
        HStack {
            Text(title)
            Spacer()
            control()
        }
    }

    private func projectRow(name: String, badge: String?, urlText: String, url: String, accent: Bool) -> some View {
        HStack {
            HStack(spacing: 6) {
                Text(name)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(.white.opacity(0.92))
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.white.opacity(0.75))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.10))
                        .clipShape(Capsule())
                }
            }

            Text(urlText)
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundColor(.white.opacity(0.5))
                .lineLimit(1)

            Spacer()

            Button {
                if let target = URL(string: url) {
                    NSWorkspace.shared.open(target)
                }
            } label: {
                Text("GitHub")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(accent ? .white : .white.opacity(0.9))
                    .padding(.horizontal, 11)
                    .padding(.vertical, 4)
                    .background(
                        Group {
                            if accent {
                                LinearGradient(
                                    colors: [Color(red: 0.25, green: 0.65, blue: 1.0), Color(red: 0.45, green: 0.40, blue: 0.98)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            } else {
                                Color.white.opacity(0.08)
                            }
                        }
                    )
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(accent ? Color.clear : Color.white.opacity(0.16), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.055))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
    }
}
