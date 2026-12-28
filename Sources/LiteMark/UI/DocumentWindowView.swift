import SwiftUI

/// 单文档窗口主视图（LiteNetBox 氛围渐变 + Cards-on-Glass 风格）
struct DocumentWindowView: View {
    @ObservedObject var document: DocumentState
    @ObservedObject var settings: EditorSettings = .shared
    @ObservedObject var l10n: L10n = .shared

    var onOpenDroppedFiles: (([URL]) -> Void)?
    var onSave: (() -> Void)?
    var onOpen: (() -> Void)?
    var onOpenSettings: (() -> Void)?

    var body: some View {
        ZStack {
            // 底层原生毛玻璃
            VisualEffectView(
                material: settings.isDarkMode ? .hudWindow : .sidebar,
                blendingMode: .behindWindow,
                state: .active
            )
            .ignoresSafeArea()

            // 深邃氛围感多色渐变背景（随窗口浓度调节）
            atmosphericBackground
                .opacity(max(0.10, min(1.0, settings.windowOpacity)))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部磨砂玻璃工具栏（预留系统红绿灯间距）
                topBar

                // 主工作区：Cards-on-Glass 卡片
                mainWorkspace
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 极简磨砂底部状态栏
                if settings.showStatusBar {
                    statusBar
                }
            }
        }
        .preferredColorScheme(settings.isDarkMode ? .dark : .light)
    }

    @ViewBuilder
    private var atmosphericBackground: some View {
        if settings.isDarkMode {
            let palette = settings.themePalette
            ZStack {
                LinearGradient(
                    colors: palette.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                RadialGradient(
                    colors: [palette.primaryGlow, .clear],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 460
                )

                RadialGradient(
                    colors: [palette.secondaryGlow, .clear],
                    center: .bottomTrailing,
                    startRadius: 20,
                    endRadius: 500
                )
            }
        } else {
            Color(red: 0.96, green: 0.97, blue: 0.99)
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            // 语法格式选择器（与下方内容卡片左边 100% 对齐）
            Menu {
                ForEach(FileSyntaxType.allCases) { type in
                    Button {
                        document.syntaxType = type
                        if !type.supportsPreview && document.viewMode != .editorOnly {
                            document.viewMode = .editorOnly
                        }
                    } label: {
                        HStack {
                            Text(type.displayName)
                            if document.syntaxType == type {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: document.syntaxType == .markdown ? "doc.richtext" : "doc.text")
                        .font(.system(size: 10.5))
                    Text(document.syntaxType.badgeText)
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 3.5)
                .background(Color.white.opacity(settings.isDarkMode ? 0.08 : 0.6))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(settings.isDarkMode ? 0.14 : 0.2), lineWidth: 1))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(L10n.tr("tooltip.syntax"))

            Spacer()

            // 视图模式切换（柔和胶囊高亮：仅编辑 / 仅预览 / 分栏预览）
            if document.syntaxType.supportsPreview {
                HStack(spacing: 3) {
                    ForEach(EditorViewMode.allCases) { mode in
                        let isSelected = document.viewMode == mode
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                document.viewMode = mode
                            }
                        } label: {
                            Image(systemName: mode.systemImage)
                                .font(.system(size: 11.5, weight: isSelected ? .semibold : .regular))
                                .foregroundColor(isSelected ? .white : (settings.isDarkMode ? .white.opacity(0.65) : .secondary))
                                .frame(width: 30, height: 22)
                                .background(
                                    Group {
                                        if isSelected {
                                            LinearGradient(
                                                colors: [Color(red: 0.25, green: 0.65, blue: 1.0), Color(red: 0.45, green: 0.40, blue: 0.98)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        } else {
                                            Color.clear
                                        }
                                    }
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .help(mode.localizedTitle)
                    }
                }
                .padding(3)
                .background(Color.white.opacity(settings.isDarkMode ? 0.06 : 0.5))
                .clipShape(Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(settings.isDarkMode ? 0.12 : 0.2), lineWidth: 1))
            }

            // 快捷打开 / 保存 / 独立设置小窗口
            HStack(spacing: 6) {
                toolbarIconButton(systemName: "folder", helpText: L10n.tr("tooltip.open")) {
                    onOpen?()
                }

                toolbarIconButton(
                    systemName: document.isDirty ? "square.and.arrow.down.fill" : "square.and.arrow.down",
                    accent: document.isDirty,
                    helpText: L10n.tr("tooltip.save")
                ) {
                    onSave?()
                }

                toolbarIconButton(systemName: "slider.horizontal.3", helpText: L10n.tr("tooltip.settings")) {
                    onOpenSettings?()
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.white.opacity(settings.isDarkMode ? 0.10 : 0.15))
                .frame(height: 1)
        }
    }

    private func toolbarIconButton(systemName: String, accent: Bool = false, helpText: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(accent ? Color(red: 0.35, green: 0.78, blue: 1.0) : (settings.isDarkMode ? .white.opacity(0.78) : .primary))
                .frame(width: 26, height: 24)
                .background(Color.white.opacity(settings.isDarkMode ? 0.06 : 0.5))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .stroke(Color.white.opacity(settings.isDarkMode ? 0.12 : 0.2), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .help(helpText)
    }

    @ViewBuilder
    private var mainWorkspace: some View {
        switch document.viewMode {
        case .editorOnly:
            glassCard {
                CodeEditorView(
                    document: document,
                    settings: settings,
                    onOpenDroppedFiles: onOpenDroppedFiles
                )
            }
        case .previewOnly:
            glassCard {
                MarkdownPreviewView(
                    content: document.content,
                    syntaxType: document.syntaxType,
                    isDark: settings.isDarkMode,
                    fontSize: settings.fontSize,
                    baseURL: document.fileURL?.deletingLastPathComponent(),
                    rtfPreviewHTML: document.isDirty ? nil : document.rtfPreviewHTML
                )
            }
        case .split:
            HSplitView {
                glassCard {
                    CodeEditorView(
                        document: document,
                        settings: settings,
                        onOpenDroppedFiles: onOpenDroppedFiles
                    )
                }
                .frame(minWidth: 160, maxWidth: .infinity, maxHeight: .infinity)

                glassCard {
                    MarkdownPreviewView(
                        content: document.content,
                        syntaxType: document.syntaxType,
                        isDark: settings.isDarkMode,
                        fontSize: settings.fontSize,
                        baseURL: document.fileURL?.deletingLastPathComponent(),
                        rtfPreviewHTML: document.isDirty ? nil : document.rtfPreviewHTML
                    )
                }
                .frame(minWidth: 160, maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    @ViewBuilder
    private func glassCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(settings.isDarkMode ? 0.055 : 0.72))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.white.opacity(settings.isDarkMode ? 0.14 : 0.35), lineWidth: 1)
            )
    }

    private var statusBar: some View {
        HStack(spacing: 14) {
            Text(L10n.tr("status.cursor", document.cursorLine, document.cursorColumn))
            Text("·")
                .opacity(0.4)
            Text(L10n.tr("status.lines", document.lineCount))
            Text("·")
                .opacity(0.4)
            Text(L10n.tr("status.chars", document.characterCount))

            Spacer()

            if let url = document.fileURL {
                Text(url.path)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .opacity(0.65)
            }

            Text(document.encodingName)
                .padding(.horizontal, 6)
                .padding(.vertical, 1.5)
                .background(Color.white.opacity(settings.isDarkMode ? 0.08 : 0.4))
                .clipShape(Capsule())
        }
        .font(.system(size: 11, design: .monospaced))
        .foregroundColor(settings.isDarkMode ? .white.opacity(0.65) : .secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(settings.isDarkMode ? 0.08 : 0.15))
                .frame(height: 1)
        }
    }
}
