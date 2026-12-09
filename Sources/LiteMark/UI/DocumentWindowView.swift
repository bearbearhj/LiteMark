import SwiftUI

/// 单文档窗口主视图
struct DocumentWindowView: View {
    @ObservedObject var document: DocumentState
    @ObservedObject var settings: EditorSettings = .shared
    @ObservedObject var l10n: L10n = .shared

    var onOpenDroppedFiles: (([URL]) -> Void)?
    var onSave: (() -> Void)?
    var onOpen: (() -> Void)?

    @State private var showSettingsPopover = false
    @State private var splitRatio: CGFloat = 0.52
    @State private var defaultAppStatus: String?

    var body: some View {
        ZStack {
            // 底层原生毛玻璃
            VisualEffectView(
                material: settings.isDarkMode ? .hudWindow : .sidebar,
                blendingMode: .behindWindow,
                state: .active
            )
            .ignoresSafeArea()

            // 可调半透明遮罩层（10% ~ 100% 连续控制通透度）
            (settings.isDarkMode ? Color(red: 0.07, green: 0.08, blue: 0.10) : Color.white)
                .opacity(max(0.10, min(1.0, settings.windowOpacity)))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 极简顶部栏（融合标题区）
                topBar

                Divider()
                    .opacity(settings.isDarkMode ? 0.14 : 0.1)

                // 主工作区：支持仅编辑 / 分栏预览 / 仅预览
                mainWorkspace
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 极简底部状态栏
                if settings.showStatusBar {
                    Divider()
                        .opacity(settings.isDarkMode ? 0.14 : 0.1)
                    statusBar
                }
            }
        }
        .preferredColorScheme(settings.isDarkMode ? .dark : .light)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            // 语法格式选择器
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
                        .font(.system(size: 11))
                    Text(document.syntaxType.badgeText)
                        .font(.system(size: 11, weight: .medium))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.primary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(L10n.tr("tooltip.syntax"))

            Spacer()

            // 视图模式切换（Markdown / HTML / RTF 支持分栏或预览）
            if document.syntaxType.supportsPreview {
                Picker("", selection: $document.viewMode) {
                    ForEach(EditorViewMode.allCases) { mode in
                        Image(systemName: mode.systemImage)
                            .tag(mode)
                            .help(mode.localizedTitle)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 110)
            }

            // 快捷打开 / 保存
            Button {
                onOpen?()
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help(L10n.tr("tooltip.open"))

            Button {
                onSave?()
            } label: {
                Image(systemName: document.isDirty ? "square.and.arrow.down.fill" : "square.and.arrow.down")
                    .font(.system(size: 12))
                    .foregroundColor(document.isDirty ? .accentColor : .secondary)
            }
            .buttonStyle(.borderless)
            .help(L10n.tr("tooltip.save"))

            // 外观与编辑器设置弹窗
            Button {
                showSettingsPopover.toggle()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help(L10n.tr("tooltip.settings"))
            .popover(isPresented: $showSettingsPopover, arrowEdge: .bottom) {
                settingsPopover
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var mainWorkspace: some View {
        switch document.viewMode {
        case .editorOnly:
            CodeEditorView(
                document: document,
                settings: settings,
                onOpenDroppedFiles: onOpenDroppedFiles
            )
        case .previewOnly:
            MarkdownPreviewView(
                content: document.content,
                syntaxType: document.syntaxType,
                isDark: settings.isDarkMode,
                fontSize: settings.fontSize,
                baseURL: document.fileURL?.deletingLastPathComponent(),
                rtfPreviewHTML: document.isDirty ? nil : document.rtfPreviewHTML
            )
        case .split:
            HSplitView {
                CodeEditorView(
                    document: document,
                    settings: settings,
                    onOpenDroppedFiles: onOpenDroppedFiles
                )
                .frame(minWidth: 160, maxWidth: .infinity, maxHeight: .infinity)

                MarkdownPreviewView(
                    content: document.content,
                    syntaxType: document.syntaxType,
                    isDark: settings.isDarkMode,
                    fontSize: settings.fontSize,
                    baseURL: document.fileURL?.deletingLastPathComponent(),
                    rtfPreviewHTML: document.isDirty ? nil : document.rtfPreviewHTML
                )
                .frame(minWidth: 160, maxWidth: .infinity, maxHeight: .infinity)
            }
        }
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
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Color.primary.opacity(0.06))
                .cornerRadius(3)
        }
        .font(.system(size: 11, design: .monospaced))
        .foregroundColor(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
    }

    private var settingsPopover: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.tr("settings.title"))
                .font(.headline)

            Toggle(L10n.tr("settings.darkMode"), isOn: $settings.isDarkMode)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.tr("settings.opacity"))
                    Spacer()
                    Text("\(Int(settings.windowOpacity * 100))%")
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $settings.windowOpacity, in: 0.10...1.00)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.tr("settings.fontSize"))
                    Spacer()
                    Text("\(Int(settings.fontSize)) pt")
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $settings.fontSize, in: 10...28, step: 1)
            }

            Divider()

            Toggle(L10n.tr("settings.lineNumbers"), isOn: $settings.showLineNumbers)
            Toggle(L10n.tr("settings.wordWrap"), isOn: $settings.wordWrap)
            Toggle(L10n.tr("settings.autoPair"), isOn: $settings.autoPair)
            Toggle(L10n.tr("settings.statusBar"), isOn: $settings.showStatusBar)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.tr("settings.defaultAppsTitle"))
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Button {
                    DefaultAppHelper.setLiteMarkAsDefault(for: .markdownOnly) { count, errors in
                        if errors.isEmpty {
                            defaultAppStatus = L10n.tr("settings.defaultSuccess", count)
                        } else {
                            defaultAppStatus = L10n.tr("settings.defaultPartial", count)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "doc.richtext")
                        Text(L10n.tr("settings.setDefaultMd"))
                        Spacer()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    DefaultAppHelper.setLiteMarkAsDefault(for: .allSupportedText) { count, errors in
                        if errors.isEmpty {
                            defaultAppStatus = L10n.tr("settings.defaultSuccess", count)
                        } else {
                            defaultAppStatus = L10n.tr("settings.defaultPartial", count)
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "checkmark.seal")
                        Text(L10n.tr("settings.setDefaultAll"))
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                if let status = defaultAppStatus {
                    Text(status)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(width: 280)
    }
}
