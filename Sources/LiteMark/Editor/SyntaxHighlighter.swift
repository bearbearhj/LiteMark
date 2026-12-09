import AppKit

/// 轻量级多格式语法高亮器（参考 CotEditor 柔和配色）
final class SyntaxHighlighter {
    struct Theme {
        let text: NSColor
        let comment: NSColor
        let keyword: NSColor
        let string: NSColor
        let number: NSColor
        let heading: NSColor
        let code: NSColor
        let link: NSColor
        let quote: NSColor
        let tag: NSColor
        let attribute: NSColor
        let section: NSColor

        static func current(isDark: Bool) -> Theme {
            if isDark {
                return Theme(
                    text: NSColor(calibratedWhite: 0.90, alpha: 1.0),
                    comment: NSColor(calibratedRed: 0.45, green: 0.52, blue: 0.58, alpha: 1.0),
                    keyword: NSColor(calibratedRed: 0.95, green: 0.48, blue: 0.62, alpha: 1.0),
                    string: NSColor(calibratedRed: 0.56, green: 0.82, blue: 0.56, alpha: 1.0),
                    number: NSColor(calibratedRed: 0.82, green: 0.68, blue: 0.98, alpha: 1.0),
                    heading: NSColor(calibratedRed: 0.44, green: 0.76, blue: 0.98, alpha: 1.0),
                    code: NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.48, alpha: 1.0),
                    link: NSColor(calibratedRed: 0.40, green: 0.85, blue: 0.86, alpha: 1.0),
                    quote: NSColor(calibratedRed: 0.62, green: 0.68, blue: 0.74, alpha: 1.0),
                    tag: NSColor(calibratedRed: 0.44, green: 0.76, blue: 0.98, alpha: 1.0),
                    attribute: NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.48, alpha: 1.0),
                    section: NSColor(calibratedRed: 0.95, green: 0.58, blue: 0.42, alpha: 1.0)
                )
            } else {
                return Theme(
                    text: NSColor(calibratedWhite: 0.14, alpha: 1.0),
                    comment: NSColor(calibratedRed: 0.42, green: 0.48, blue: 0.54, alpha: 1.0),
                    keyword: NSColor(calibratedRed: 0.72, green: 0.14, blue: 0.36, alpha: 1.0),
                    string: NSColor(calibratedRed: 0.12, green: 0.52, blue: 0.24, alpha: 1.0),
                    number: NSColor(calibratedRed: 0.46, green: 0.24, blue: 0.76, alpha: 1.0),
                    heading: NSColor(calibratedRed: 0.08, green: 0.40, blue: 0.76, alpha: 1.0),
                    code: NSColor(calibratedRed: 0.68, green: 0.36, blue: 0.06, alpha: 1.0),
                    link: NSColor(calibratedRed: 0.04, green: 0.52, blue: 0.58, alpha: 1.0),
                    quote: NSColor(calibratedRed: 0.38, green: 0.44, blue: 0.50, alpha: 1.0),
                    tag: NSColor(calibratedRed: 0.08, green: 0.40, blue: 0.76, alpha: 1.0),
                    attribute: NSColor(calibratedRed: 0.64, green: 0.34, blue: 0.08, alpha: 1.0),
                    section: NSColor(calibratedRed: 0.76, green: 0.28, blue: 0.12, alpha: 1.0)
                )
            }
        }
    }

    private struct Rule {
        let regex: NSRegularExpression?
        let colorKeyPath: KeyPath<Theme, NSColor>
        let isBold: Bool
        let isItalic: Bool
        let captureGroup: Int

        init(
            _ pattern: String,
            options: NSRegularExpression.Options = [.anchorsMatchLines],
            color: KeyPath<Theme, NSColor>,
            bold: Bool = false,
            italic: Bool = false,
            captureGroup: Int = 0
        ) {
            self.regex = try? NSRegularExpression(pattern: pattern, options: options)
            self.colorKeyPath = color
            self.isBold = bold
            self.isItalic = italic
            self.captureGroup = captureGroup
        }
    }

    private static let markdownRules: [Rule] = [
        // 围栏代码块
        Rule("```[\\s\\S]*?```", options: [], color: \.code),
        // 标题
        Rule("^#{1,6}\\s+.*$", color: \.heading, bold: true),
        // 引用
        Rule("^>.*$", color: \.quote, italic: true),
        // 列表项与任务框
        Rule("^\\s*([-*+]|\\d+\\.)\\s+(\\[[ xX]\\]\\s+)?", color: \.keyword, bold: true),
        // 行内代码
        Rule("`[^`\\n]+`", options: [], color: \.code),
        // 粗体
        Rule("(\\*\\*|__)(?=\\S)(?:.*?\\S)\\1", options: [], color: \.text, bold: true),
        // 斜体
        Rule("(\\*|_)(?=\\S)(?:[^\\n]*?\\S)\\1", options: [], color: \.text, italic: true),
        // 链接与图片
        Rule("!?\\[[^\\]]*\\]\\([^\\)]*\\)", options: [], color: \.link),
        // 删除线
        Rule("~~[^~\\n]+~~", options: [], color: \.comment),
        // 表格分隔线与管道符
        Rule("^\\s*\\|?(?:\\s*:?-{3,}:?\\s*\\|)+.*$", color: \.comment),
        // 分割线
        Rule("^\\s*([-*_]){3,}\\s*$", color: \.comment)
    ]

    private static let iniRules: [Rule] = [
        Rule("(?:^|\\s)[;#].*$", color: \.comment),
        Rule("^\\[[^\\]]+\\]", color: \.section, bold: true),
        Rule("^([^=:\\s;#][^=:]*)\\s*([=:])", color: \.keyword, captureGroup: 1),
        Rule("([\"']).*?\\1", options: [], color: \.string),
        Rule("[=:]\\s*(true|false|yes|no|on|off|\\d+(?:\\.\\d+)?)\\b", options: [.caseInsensitive], color: \.number, captureGroup: 1)
    ]

    private static let htmlRules: [Rule] = [
        Rule("<!--([\\s\\S]*?)-->", options: [], color: \.comment),
        Rule("<!DOCTYPE[^>]*>", options: [.caseInsensitive], color: \.keyword),
        Rule("</?[A-Za-z][A-Za-z0-9:-]*", options: [], color: \.tag, bold: true),
        Rule("/?>", options: [], color: \.tag),
        Rule("\\b[A-Za-z_:][A-Za-z0-9_.:-]*(?=\\s*=)", options: [], color: \.attribute),
        Rule("([\"'])(?:\\\\.|[^\\\\])*?\\1", options: [], color: \.string)
    ]

    private static let jsonRules: [Rule] = [
        Rule("//.*$", color: \.comment),
        Rule("\"([^\"\\\\]|\\\\.)*\"(?=\\s*:)", options: [], color: \.tag, bold: true),
        Rule("(?<=:)\\s*\"([^\"\\\\]|\\\\.)*\"", options: [], color: \.string),
        Rule("\\b(true|false|null)\\b", options: [], color: \.keyword, bold: true),
        Rule("-?\\b\\d+(?:\\.\\d+)?(?:[eE][+-]?\\d+)?\\b", options: [], color: \.number)
    ]

    private static let codeRules: [Rule] = [
        Rule("(//|#).*$", color: \.comment),
        Rule("/\\*[\\s\\S]*?\\*/", options: [], color: \.comment),
        Rule("([\"'`])(?:\\\\.|[^\\\\])*?\\1", options: [], color: \.string),
        Rule("^\\s*([A-Za-z0-9_.-]+)(?=\\s*:)", color: \.tag, captureGroup: 1),
        Rule("\\b(func|def|class|struct|enum|let|var|const|if|else|elif|for|while|return|import|from|export|switch|case|break|continue|try|catch|async|await|true|false|null|nil|None|self|this)\\b", options: [], color: \.keyword, bold: true),
        Rule("\\b\\d+(?:\\.\\d+)?\\b", options: [], color: \.number)
    ]

    /// 对整个文本存储应用语法高亮
    static func highlight(textStorage: NSTextStorage, syntax: FileSyntaxType, fontSize: CGFloat, isDark: Bool) {
        let fullLength = textStorage.length
        guard fullLength > 0 else { return }

        // 限制超长文本全量正则，防止卡顿（超过 30 万字符仅做基础样式）
        let theme = Theme.current(isDark: isDark)
        let baseFont = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .regular)
        let boldFont = NSFont.monospacedSystemFont(ofSize: fontSize, weight: .bold)
        let italicFont = NSFontManager.shared.convert(baseFont, toHaveTrait: .italicFontMask)

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = max(3, fontSize * 0.28)

        let fullRange = NSRange(location: 0, length: fullLength)

        textStorage.beginEditing()
        textStorage.removeAttribute(.foregroundColor, range: fullRange)
        textStorage.addAttributes([
            .font: baseFont,
            .foregroundColor: theme.text,
            .paragraphStyle: paragraphStyle
        ], range: fullRange)

        if fullLength <= 300_000 {
            let rules: [Rule]
            switch syntax {
            case .markdown: rules = markdownRules
            case .ini: rules = iniRules
            case .html: rules = htmlRules
            case .json: rules = jsonRules
            case .code: rules = codeRules
            case .plainText, .rtf: rules = []
            }

            let string = textStorage.string
            for rule in rules {
                guard let regex = rule.regex else { continue }
                let matches = regex.matches(in: string, options: [], range: fullRange)
                let color = theme[keyPath: rule.colorKeyPath]
                for match in matches {
                    let targetRange: NSRange
                    if rule.captureGroup > 0 && rule.captureGroup <= regex.numberOfCaptureGroups {
                        targetRange = match.range(at: rule.captureGroup)
                    } else {
                        targetRange = match.range
                    }
                    guard targetRange.location != NSNotFound,
                          targetRange.location + targetRange.length <= fullLength else { continue }
                    textStorage.addAttribute(.foregroundColor, value: color, range: targetRange)
                    if rule.isBold {
                        textStorage.addAttribute(.font, value: boldFont, range: targetRange)
                    } else if rule.isItalic {
                        textStorage.addAttribute(.font, value: italicFont, range: targetRange)
                    }
                }
            }
        }
        textStorage.endEditing()
    }
}
