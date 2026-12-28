import SwiftUI
import AppKit

/// 独立设置小窗口视图（与主界面保持一致的深海蓝紫渐变 + Cards-on-Glass 风格）
struct SettingsWindowView: View {
    @ObservedObject var settings: EditorSettings = .shared
    @ObservedObject var l10n: L10n = .shared
    @State private var defaultAppStatus: String?

    var body: some View {
        ZStack {
            let palette = settings.themePalette
            // 深邃氛围感多色渐变背景（随设置主题色板联动）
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
                endRadius: 340
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [palette.secondaryGlow, .clear],
                center: .bottomTrailing,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()

            VStack(spacing: 14) {
                // 标题栏区域
                HStack {
                    Text(L10n.tr("settings.title"))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(0.92))
                    Spacer()
                }
                .padding(.top, 6)

                // 卡片 1：外观与排版设置
                glassCard {
                    VStack(alignment: .leading, spacing: 11) {
                        Toggle(L10n.tr("settings.darkMode"), isOn: $settings.isDarkMode)
                            .toggleStyle(.switch)
                            .controlSize(.small)

                        // 界面语言切换（跟随系统 / EN / 简中 / 繁中）
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.tr("settings.language"))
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
                                            .minimumScaleFactor(0.85)
                                            .padding(.horizontal, 9)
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

                        // 氛围主题色板选择
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.tr("settings.theme"))
                            HStack(spacing: 6) {
                                ForEach(ThemePalette.allCases) { p in
                                    let isSelected = settings.themePalette == p
                                    Button {
                                        settings.themePalette = p
                                    } label: {
                                        HStack(spacing: 5) {
                                            Circle()
                                                .fill(p.previewDot)
                                                .frame(width: 8, height: 8)
                                            Text(p.localizedName)
                                                .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.85)
                                        }
                                        .padding(.horizontal, 8)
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

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(L10n.tr("settings.opacity"))
                                Spacer()
                                Text("\(Int(settings.windowOpacity * 100))%")
                                    .foregroundColor(.white.opacity(0.65))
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
                                    .foregroundColor(.white.opacity(0.65))
                                    .monospacedDigit()
                            }
                            Slider(value: $settings.fontSize, in: 10...28, step: 1)
                                .tint(Color(red: 0.25, green: 0.65, blue: 1.0))
                        }

                        Divider().overlay(Color.white.opacity(0.12))

                        Toggle(L10n.tr("settings.lineNumbers"), isOn: $settings.showLineNumbers)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        Toggle(L10n.tr("settings.wordWrap"), isOn: $settings.wordWrap)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        Toggle(L10n.tr("settings.autoPair"), isOn: $settings.autoPair)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        Toggle(L10n.tr("settings.statusBar"), isOn: $settings.showStatusBar)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                    }
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(0.88))
                }

                // 卡片 2：默认文件关联 & Quick Look
                glassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.tr("settings.defaultAppsTitle"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(.white.opacity(0.92))

                        Button {
                            DefaultAppHelper.setLiteMarkAsDefault(for: .markdownOnly) { count, errors in
                                defaultAppStatus = errors.isEmpty
                                    ? L10n.tr("settings.defaultSuccess", count)
                                    : L10n.tr("settings.defaultPartial", count)
                            }
                        } label: {
                            HStack {
                                Text(L10n.tr("settings.setDefaultMd"))
                                    .font(.system(size: 12, weight: .medium))
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        Button {
                            DefaultAppHelper.setLiteMarkAsDefault(for: .allSupportedText) { count, errors in
                                defaultAppStatus = errors.isEmpty
                                    ? L10n.tr("settings.defaultSuccess", count)
                                    : L10n.tr("settings.defaultPartial", count)
                            }
                        } label: {
                            HStack {
                                Text(L10n.tr("settings.setDefaultAll"))
                                    .font(.system(size: 12, weight: .semibold))
                                Spacer()
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.22, green: 0.68, blue: 1.0), Color(red: 0.46, green: 0.38, blue: 0.98)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(Capsule())
                            .shadow(color: Color(red: 0.28, green: 0.58, blue: 1.0).opacity(0.35), radius: 8, y: 2)
                        }
                        .buttonStyle(.plain)

                        if let status = defaultAppStatus {
                            Text(status)
                                .font(.system(size: 11))
                                .foregroundColor(Color(red: 0.45, green: 0.85, blue: 0.95))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                // 卡片 3：GitHub 项目主页链接
                glassCard {
                    VStack(spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("LiteMark")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.92))
                                Text("github.com/bearbearhj/LiteMark")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.55))
                            }

                            Spacer()

                            Button {
                                if let url = URL(string: "https://github.com/bearbearhj/LiteMark") {
                                    NSWorkspace.shared.open(url)
                                }
                            } label: {
                                Text("GitHub")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(
                                        LinearGradient(
                                            colors: [Color(red: 0.25, green: 0.65, blue: 1.0), Color(red: 0.45, green: 0.40, blue: 0.98)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }

                        Divider().overlay(Color.white.opacity(0.10))

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("LiteNetBox")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.92))
                                Text("github.com/bearbearhj/LiteNetBox")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.55))
                            }

                            Spacer()

                            Button {
                                if let url = URL(string: "https://github.com/bearbearhj/LiteNetBox") {
                                    NSWorkspace.shared.open(url)
                                }
                            } label: {
                                Text("GitHub")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.9))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(Color.white.opacity(0.08))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(18)
        }
        .preferredColorScheme(.dark)
        .frame(width: 340)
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
