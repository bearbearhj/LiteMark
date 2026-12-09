import SwiftUI

/// 单文档窗口主视图
struct DocumentWindowView: View {
    @ObservedObject var document: DocumentState
    @ObservedObject var settings: EditorSettings = .shared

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

                // CotEditor 风格底部状态栏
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
                            Text(type.rawValue)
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
            .help("切换当前文档语法高亮模式")

            Spacer()

            // 视图模式切换（Markdown / HTML 支持分栏或预览）
            if document.syntaxType.supportsPreview {
                Picker("", selection: $document.viewMode) {
                    ForEach(EditorViewMode.allCases) { mode in
                        Image(systemName: mode.systemImage)
                            .tag(mode)
                            .help(mode.rawValue)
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
            .help("打开文件 (⌘O)")

            Button {
                onSave?()
            } label: {
                Image(systemName: document.isDirty ? "square.and.arrow.down.fill" : "square.and.arrow.down")
                    .font(.system(size: 12))
                    .foregroundColor(document.isDirty ? .accentColor : .secondary)
            }
            .buttonStyle(.borderless)
            .help("保存文件 (⌘S)")

            // 外观与编辑器设置弹窗
            Button {
                showSettingsPopover.toggle()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .help("界面透明度与编辑器设置")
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
            Text("行 \(document.cursorLine), 列 \(document.cursorColumn)")
            Text("·")
                .opacity(0.4)
            Text("\(document.lineCount) 行")
            Text("·")
                .opacity(0.4)
            Text("\(document.characterCount) 字符")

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
            Text("外观与编辑器设置")
                .font(.headline)

            Toggle("暗色模式 (Dark Mode)", isOn: $settings.isDarkMode)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("窗口背景浓度")
                    Spacer()
                    Text("\(Int(settings.windowOpacity * 100))%")
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $settings.windowOpacity, in: 0.10...1.00)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("字体大小")
                    Spacer()
                    Text("\(Int(settings.fontSize)) pt")
                        .foregroundColor(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $settings.fontSize, in: 10...28, step: 1)
            }

            Divider()

            Toggle("显示行号", isOn: $settings.showLineNumbers)
            Toggle("自动换行", isOn: $settings.wordWrap)
            Toggle("括号与引号自动配对", isOn: $settings.autoPair)
            Toggle("显示底部状态栏", isOn: $settings.showStatusBar)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                Text("默认文件关联 & 空格预览")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Button {
                    DefaultAppHelper.setLiteMarkAsDefault(for: .markdownOnly) { count, errors in
                        if errors.isEmpty {
                            defaultAppStatus = "已将 Markdown 格式设为默认（\(count) 项）"
                        } else {
                            defaultAppStatus = "已关联 \(count) 项（部分系统类型受限）"
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "doc.richtext")
                        Text("仅将 .md 设为默认打开")
                        Spacer()
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button {
                    DefaultAppHelper.setLiteMarkAsDefault(for: .allSupportedText) { count, errors in
                        if errors.isEmpty {
                            defaultAppStatus = "已将全部支持文本格式设为默认（\(count) 项）"
                        } else {
                            defaultAppStatus = "已关联 \(count) 项（部分系统类型受限）"
                        }
                    }
                } label: {
                    HStack {
                        Image(systemName: "checkmark.seal")
                        Text("设为所有支持格式默认打开")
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
