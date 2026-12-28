import SwiftUI
import AppKit

/// 支持的文本语法类型
enum FileSyntaxType: String, CaseIterable, Identifiable {
    case markdown = "Markdown"
    case plainText = "Plain Text"
    case rtf = "RTF 富文本"
    case ini = "INI / Config"
    case html = "HTML / SVG"
    case json = "JSON"
    case code = "Code / Script"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .markdown: return L10n.tr("syntax.markdown")
        case .plainText: return L10n.tr("syntax.plainText")
        case .rtf: return L10n.tr("syntax.rtf")
        case .ini: return L10n.tr("syntax.ini")
        case .html: return L10n.tr("syntax.html")
        case .json: return L10n.tr("syntax.json")
        case .code: return L10n.tr("syntax.code")
        }
    }

    var badgeText: String {
        switch self {
        case .markdown: return "Markdown"
        case .plainText: return "TXT"
        case .rtf: return "RTF"
        case .ini: return "INI"
        case .html: return "HTML"
        case .json: return "JSON"
        case .code: return "Code"
        }
    }

    /// 是否默认支持预览面板
    var supportsPreview: Bool {
        self == .markdown || self == .html || self == .rtf
    }

    static func detect(from url: URL?) -> FileSyntaxType {
        guard let ext = url?.pathExtension.lowercased(), !ext.isEmpty else {
            return .markdown
        }
        switch ext {
        case "md", "markdown", "mdown", "mkd", "mkdn":
            return .markdown
        case "txt", "text", "log", "csv", "tsv", "srt":
            return .plainText
        case "rtf", "rtfd":
            return .rtf
        case "ini", "conf", "cfg", "toml", "env", "properties", "cnf":
            return .ini
        case "html", "htm", "xhtml", "svg":
            return .html
        case "json", "jsonc", "geojson":
            return .json
        case "xml", "plist", "css", "scss", "js", "ts", "jsx", "tsx", "py", "sh", "zsh", "bash", "swift", "yaml", "yml", "c", "cpp", "h", "rs", "go":
            return .code
        default:
            return .plainText
        }
    }
}

/// 编辑器视图模式
enum EditorViewMode: String, CaseIterable, Identifiable {
    case editorOnly
    case previewOnly
    case split

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .editorOnly: return L10n.tr("viewMode.editorOnly")
        case .split: return L10n.tr("viewMode.split")
        case .previewOnly: return L10n.tr("viewMode.previewOnly")
        }
    }

    var systemImage: String {
        switch self {
        case .editorOnly: return "doc.plaintext"
        case .split: return "rectangle.split.2x1"
        case .previewOnly: return "eye"
        }
    }
}

/// 编辑器氛围主题色板
enum ThemePalette: String, CaseIterable, Identifiable {
    case deepSlate = "deepSlate"
    case midnightBlue = "midnightBlue"
    case forestTeal = "forestTeal"
    case softViolet = "softViolet"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .deepSlate: return L10n.tr("theme.deepSlate")
        case .midnightBlue: return L10n.tr("theme.midnightBlue")
        case .forestTeal: return L10n.tr("theme.forestTeal")
        case .softViolet: return L10n.tr("theme.softViolet")
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .deepSlate:
            // 默认：纯正中性深灰，无蓝紫倾向
            return [
                Color(white: 0.11),
                Color(white: 0.13),
                Color(white: 0.10)
            ]
        case .midnightBlue:
            return [
                Color(red: 0.06, green: 0.09, blue: 0.15),
                Color(red: 0.07, green: 0.11, blue: 0.18),
                Color(red: 0.05, green: 0.10, blue: 0.16)
            ]
        case .forestTeal:
            return [
                Color(red: 0.06, green: 0.11, blue: 0.12),
                Color(red: 0.07, green: 0.13, blue: 0.14),
                Color(red: 0.05, green: 0.10, blue: 0.12)
            ]
        case .softViolet:
            return [
                Color(red: 0.09, green: 0.09, blue: 0.15),
                Color(red: 0.11, green: 0.10, blue: 0.19),
                Color(red: 0.08, green: 0.12, blue: 0.17)
            ]
        }
    }

    var primaryGlow: Color {
        switch self {
        case .deepSlate: return Color.white.opacity(0.06)
        case .midnightBlue: return Color(red: 0.18, green: 0.48, blue: 0.90).opacity(0.18)
        case .forestTeal: return Color(red: 0.14, green: 0.65, blue: 0.58).opacity(0.16)
        case .softViolet: return Color(red: 0.35, green: 0.25, blue: 0.85).opacity(0.16)
        }
    }

    var secondaryGlow: Color {
        switch self {
        case .deepSlate: return Color.white.opacity(0.04)
        case .midnightBlue: return Color(red: 0.12, green: 0.65, blue: 0.75).opacity(0.14)
        case .forestTeal: return Color(red: 0.20, green: 0.50, blue: 0.70).opacity(0.14)
        case .softViolet: return Color(red: 0.12, green: 0.72, blue: 0.68).opacity(0.14)
        }
    }

    var previewDot: Color {
        switch self {
        case .deepSlate: return Color(white: 0.55)
        case .midnightBlue: return Color(red: 0.25, green: 0.60, blue: 0.95)
        case .forestTeal: return Color(red: 0.20, green: 0.76, blue: 0.66)
        case .softViolet: return Color(red: 0.55, green: 0.45, blue: 0.92)
        }
    }
}

/// 全局持久化设置
final class EditorSettings: ObservableObject {
    static let shared = EditorSettings()

    @AppStorage("isDarkMode") var isDarkMode: Bool = true {
        didSet {
            applyAppearance()
            objectWillChange.send()
        }
    }
    @AppStorage("themePalette") var themePaletteRaw: String = ThemePalette.deepSlate.rawValue {
        didSet {
            objectWillChange.send()
        }
    }

    var themePalette: ThemePalette {
        get { ThemePalette(rawValue: themePaletteRaw) ?? .deepSlate }
        set { themePaletteRaw = newValue.rawValue }
    }
    @AppStorage("windowOpacity") var windowOpacity: Double = 0.86
    @AppStorage("fontSize") var fontSize: Double = 14.0
    @AppStorage("showLineNumbers") var showLineNumbers: Bool = true
    @AppStorage("wordWrap") var wordWrap: Bool = true
    @AppStorage("autoPair") var autoPair: Bool = true
    @AppStorage("showStatusBar") var showStatusBar: Bool = true

    private init() {}

    func applyAppearance() {
        DispatchQueue.main.async {
            NSApp?.appearance = NSAppearance(named: self.isDarkMode ? .darkAqua : .aqua)
        }
    }

    func increaseFontSize() {
        fontSize = min(32.0, fontSize + 1.0)
    }

    func decreaseFontSize() {
        fontSize = max(10.0, fontSize - 1.0)
    }

    func resetFontSize() {
        fontSize = 14.0
    }
}

/// 单窗口文档状态
final class DocumentState: ObservableObject, Identifiable {
    let id = UUID()

    @Published var fileURL: URL? {
        didSet {
            updateTitle()
        }
    }
    @Published var content: String = ""
    @Published var isDirty: Bool = false
    @Published var syntaxType: FileSyntaxType = .markdown {
        didSet {
            if fileURL == nil {
                updateTitle()
            }
        }
    }
    @Published var viewMode: EditorViewMode = .previewOnly
    @Published var cursorLine: Int = 1
    @Published var cursorColumn: Int = 1
    @Published var encodingName: String = "UTF-8"
    @Published var windowTitle: String = L10n.tr("doc.untitled.md")
    @Published var rtfPreviewHTML: String?

    var onTitleChanged: ((String, Bool) -> Void)?

    init(fileURL: URL? = nil, content: String = "") {
        self.fileURL = fileURL
        self.content = content
        let detected = FileSyntaxType.detect(from: fileURL)
        self.syntaxType = detected
        // Markdown 与 RTF 默认仅预览，其他纯文本格式默认仅编辑
        self.viewMode = (detected == .markdown || detected == .rtf) ? .previewOnly : .editorOnly
        updateTitle()
    }

    func updateTitle() {
        if let url = fileURL {
            windowTitle = url.lastPathComponent
        } else {
            windowTitle = syntaxType == .markdown ? L10n.tr("doc.untitled.md") : L10n.tr("doc.untitled.txt")
        }
        onTitleChanged?(windowTitle, isDirty)
    }

    func markDirty(_ dirty: Bool) {
        if isDirty != dirty {
            isDirty = dirty
            onTitleChanged?(windowTitle, isDirty)
        }
    }

    var lineCount: Int {
        if content.isEmpty { return 1 }
        var count = 1
        for ch in content where ch == "\n" {
            count += 1
        }
        return count
    }

    var characterCount: Int {
        content.count
    }

    /// 从磁盘加载文件，自动处理 RTF 富文本（保留原排版预览 HTML）与常见文本编码
    static func load(from url: URL) throws -> (content: String, encodingName: String, rtfHTML: String?) {
        let ext = url.pathExtension.lowercased()
        if ext == "rtf" || ext == "rtfd" {
            let docType: NSAttributedString.DocumentType = (ext == "rtfd") ? .rtfd : .rtf
            let attr = try NSAttributedString(
                url: url,
                options: [.documentType: docType],
                documentAttributes: nil
            )
            var htmlString: String?
            if let htmlData = try? attr.data(
                from: NSRange(location: 0, length: attr.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.html]
            ) {
                htmlString = String(data: htmlData, encoding: .utf8)
            }
            return (attr.string, ext.uppercased(), htmlString)
        }

        let data = try Data(contentsOf: url)
        if data.isEmpty {
            return ("", "UTF-8", nil)
        }
        if var utf8 = String(data: data, encoding: .utf8) {
            if utf8.hasPrefix("\u{FEFF}") {
                utf8.removeFirst()
                return (utf8, "UTF-8 BOM", nil)
            }
            return (utf8, "UTF-8", nil)
        }
        if let utf16 = String(data: data, encoding: .utf16) {
            return (utf16, "UTF-16", nil)
        }
        let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        if let gb = String(data: data, encoding: gb18030) {
            return (gb, "GB18030", nil)
        }
        if let latin1 = String(data: data, encoding: .isoLatin1) {
            return (latin1, "ISO-8859-1", nil)
        }
        throw NSError(domain: "LiteMark", code: 1001, userInfo: [NSLocalizedDescriptionKey: L10n.tr("error.unrecognizedEncoding")])
    }

    /// 保存到磁盘（若原文件为 RTF 则保持 RTF 格式写回，否则写入 UTF-8）
    func save(to url: URL) throws {
        if url.pathExtension.lowercased() == "rtf" {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = 4
            let attr = NSAttributedString(
                string: content,
                attributes: [
                    .font: NSFont.systemFont(ofSize: 12.5),
                    .foregroundColor: NSColor.black,
                    .paragraphStyle: paragraphStyle
                ]
            )
            let data = try attr.data(
                from: NSRange(location: 0, length: attr.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf]
            )
            try data.write(to: url, options: .atomic)
            self.fileURL = url
            self.encodingName = "RTF"
            markDirty(false)
            return
        }

        try content.write(to: url, atomically: true, encoding: .utf8)
        self.fileURL = url
        self.encodingName = "UTF-8"
        markDirty(false)
    }
}
