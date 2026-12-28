import SwiftUI
import AppKit

/// 轻量行号边栏视图
final class LineNumberRulerView: NSRulerView {
    var fontSize: CGFloat = 14 {
        didSet { needsDisplay = true }
    }
    var isDarkMode: Bool = true {
        didSet { needsDisplay = true }
    }

    private var dragStartLineRange: NSRange?

    init(scrollView: NSScrollView) {
        super.init(scrollView: scrollView, orientation: .verticalRuler)
        self.ruleThickness = 40
        self.clientView = scrollView.documentView
    }

    func updateThicknessIfNeeded() {
        guard let textView = self.clientView as? NSTextView else { return }
        let lineCount = max(1, textView.string.components(separatedBy: "\n").count)
        let digits = max(2, String(lineCount).count)
        let targetWidth = max(38, CGFloat(digits) * 8.5 + 18)
        if abs(ruleThickness - targetWidth) > 0.5 {
            ruleThickness = targetWidth
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard let textView = self.clientView as? NSTextView else { return }
        if let lineRange = lineRange(at: event) {
            dragStartLineRange = lineRange
            textView.setSelectedRange(lineRange)
            textView.window?.makeFirstResponder(textView)
            needsDisplay = true
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let textView = self.clientView as? NSTextView,
              let startRange = dragStartLineRange,
              let currentRange = lineRange(at: event) else { return }
        let unionRange = NSUnionRange(startRange, currentRange)
        textView.setSelectedRange(unionRange)
        needsDisplay = true
    }

    private func lineRange(at event: NSEvent) -> NSRange? {
        guard let textView = self.clientView as? NSTextView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer else { return nil }
        let localPoint = convert(event.locationInWindow, from: nil)
        let pointInTextView = textView.convert(NSPoint(x: textView.textContainerInset.width + 2, y: localPoint.y), from: self)
        let clampedY = max(0, pointInTextView.y - textView.textContainerInset.height)
        let glyphIndex = layoutManager.glyphIndex(
            for: NSPoint(x: 0, y: clampedY),
            in: textContainer,
            fractionOfDistanceThroughGlyph: nil
        )
        let charIndex = layoutManager.characterIndexForGlyph(at: glyphIndex)
        let nsString = textView.string as NSString
        guard charIndex <= nsString.length else { return nil }
        return nsString.lineRange(for: NSRange(location: min(charIndex, max(0, nsString.length - 1)), length: 0))
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func drawHashMarksAndLabels(in rect: NSRect) {
        guard let textView = self.clientView as? NSTextView,
              let layoutManager = textView.layoutManager,
              let textContainer = textView.textContainer else {
            return
        }

        // 绘制微弱分割线
        let separatorColor = isDarkMode
            ? NSColor.white.withAlphaComponent(0.06)
            : NSColor.black.withAlphaComponent(0.06)
        separatorColor.setFill()
        NSRect(x: bounds.width - 1, y: rect.minY, width: 1, height: rect.height).fill()

        let relativePoint = self.convert(NSPoint.zero, from: textView)
        let visibleRect = scrollView?.documentVisibleRect ?? textView.visibleRect
        let glyphRange = layoutManager.glyphRange(forBoundingRect: visibleRect, in: textContainer)
        let charRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)

        let text = textView.string as NSString
        let lineFont = NSFont.monospacedDigitSystemFont(ofSize: max(10, fontSize - 2), weight: .regular)
        let textColor = isDarkMode
            ? NSColor.white.withAlphaComponent(0.32)
            : NSColor.black.withAlphaComponent(0.36)
        let activeColor = isDarkMode
            ? NSColor.white.withAlphaComponent(0.72)
            : NSColor.black.withAlphaComponent(0.72)

        // 计算起始行号
        var lineNumber = 1
        let prefixRange = NSRange(location: 0, length: min(charRange.location, text.length))
        text.enumerateSubstrings(in: prefixRange, options: [.byLines, .substringNotRequired]) { _, _, _, _ in
            lineNumber += 1
        }

        // 获取当前光标所在位置
        let selectedLocation = textView.selectedRange().location

        var index = charRange.location
        let maxIndex = min(NSMaxRange(charRange), text.length)

        // 处理空文档
        if text.length == 0 {
            drawLineNumber(1, y: relativePoint.y + textView.textContainerInset.height, font: lineFont, color: activeColor)
            return
        }

        while index < maxIndex {
            let lineRange = text.lineRange(for: NSRange(location: index, length: 0))
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: lineRange.location)
            var lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil, withoutAdditionalLayout: true)
            lineRect.origin.y += relativePoint.y + textView.textContainerInset.height

            let isCurrentLine = NSLocationInRange(selectedLocation, lineRange) || (selectedLocation == text.length && NSMaxRange(lineRange) == text.length)
            drawLineNumber(lineNumber, y: lineRect.origin.y, font: lineFont, color: isCurrentLine ? activeColor : textColor)

            lineNumber += 1
            index = NSMaxRange(lineRange)
        }

        // 末尾有换行符时补充最后一行号
        if maxIndex == text.length && text.hasSuffix("\n") {
            let extraRect = layoutManager.extraLineFragmentRect
            if extraRect.height > 0 {
                let y = extraRect.origin.y + relativePoint.y + textView.textContainerInset.height
                let isCurrentLine = (selectedLocation == text.length)
                drawLineNumber(lineNumber, y: y, font: lineFont, color: isCurrentLine ? activeColor : textColor)
            }
        }
    }

    private func drawLineNumber(_ number: Int, y: CGFloat, font: NSFont, color: NSColor) {
        let str = "\(number)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        let size = str.size(withAttributes: attrs)
        let x = bounds.width - size.width - 10
        str.draw(at: NSPoint(x: x, y: y + 1), withAttributes: attrs)
    }
}

/// 定制 NSTextView：透明背景、智能缩进、括号配对、拖拽文件打开
final class LiteTextView: NSTextView {
    var onDropFileURLs: (([URL]) -> Void)?
    var syntaxType: FileSyntaxType = .markdown
    var autoPairEnabled: Bool = true

    override func awakeFromNib() {
        super.awakeFromNib()
        setupDragging()
    }

    override init(frame frameRect: NSRect, textContainer container: NSTextContainer?) {
        super.init(frame: frameRect, textContainer: container)
        setupDragging()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupDragging()
    }

    private func setupDragging() {
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        if sender.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) {
            return .copy
        }
        return super.draggingEntered(sender)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        if let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty {
            onDropFileURLs?(urls)
            return true
        }
        return super.performDragOperation(sender)
    }

    override func insertNewline(_ sender: Any?) {
        let currentText = string as NSString
        let cursor = selectedRange().location
        let lineRange = currentText.lineRange(for: NSRange(location: cursor, length: 0))
        let lineText = currentText.substring(with: lineRange)

        // 提取前导空白
        var indent = ""
        for ch in lineText {
            if ch == " " || ch == "\t" {
                indent.append(ch)
            } else {
                break
            }
        }

        // Markdown 列表自动续写
        if syntaxType == .markdown {
            let trimmed = String(lineText.dropFirst(indent.count)).trimmingCharacters(in: .newlines)
            if let match = trimmed.range(of: #"^(\- \[[ xX]\] |[-*+] |\d+\. )"#, options: .regularExpression) {
                let prefix = String(trimmed[match])
                let rest = String(trimmed[match.upperBound...]).trimmingCharacters(in: .whitespaces)
                if rest.isEmpty {
                    // 空列表项按回车时退出列表
                    let deleteRange = NSRange(location: lineRange.location, length: cursor - lineRange.location)
                    if shouldChangeText(in: deleteRange, replacementString: "") {
                        replaceCharacters(in: deleteRange, with: "")
                        didChangeText()
                    }
                    return
                } else {
                    var nextPrefix = prefix
                    if prefix.hasPrefix("- [") {
                        nextPrefix = "- [ ] "
                    } else if let numMatch = prefix.range(of: #"^(\d+)\. "#, options: .regularExpression),
                              let num = Int(prefix[numMatch].dropLast(2)) {
                        nextPrefix = "\(num + 1). "
                    }
                    super.insertNewline(sender)
                    insertText(indent + nextPrefix, replacementRange: selectedRange())
                    return
                }
            }
        }

        super.insertNewline(sender)
        if !indent.isEmpty {
            insertText(indent, replacementRange: selectedRange())
        }
    }

    override func insertText(_ string: Any, replacementRange: NSRange) {
        if autoPairEnabled, !hasMarkedText(), let str = string as? String, str.count == 1, selectedRange().length == 0 {
            let pairs: [String: String] = ["(": ")", "[": "]", "{": "}", "\"": "\"", "`": "`"]
            if let closing = pairs[str] {
                super.insertText(str + closing, replacementRange: replacementRange)
                setSelectedRange(NSRange(location: selectedRange().location - 1, length: 0))
                return
            }
        }
        super.insertText(string, replacementRange: replacementRange)
    }
}

/// SwiftUI 包装的原生文本编辑器
struct CodeEditorView: NSViewRepresentable {
    @ObservedObject var document: DocumentState
    @ObservedObject var settings: EditorSettings
    var onOpenDroppedFiles: (([URL]) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = !settings.wordWrap
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.autohidesScrollers = true

        let contentSize = scrollView.contentSize
        let textContainer = NSTextContainer(size: NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude))
        textContainer.widthTracksTextView = settings.wordWrap

        let layoutManager = NSLayoutManager()
        let textStorage = NSTextStorage()
        textStorage.addLayoutManager(layoutManager)
        layoutManager.addTextContainer(textContainer)

        let textView = LiteTextView(frame: NSRect(origin: .zero, size: contentSize), textContainer: textContainer)
        textView.minSize = NSSize(width: 0, height: contentSize.height)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = !settings.wordWrap
        textView.autoresizingMask = settings.wordWrap ? [.width] : [.width, .height]

        textView.drawsBackground = false
        textView.allowsUndo = true
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isContinuousSpellCheckingEnabled = false
        textView.isGrammarCheckingEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.usesFindBar = true
        textView.isIncrementalSearchingEnabled = true
        textView.textContainerInset = NSSize(width: 18, height: 16)
        textView.insertionPointColor = settings.isDarkMode ? .white : .black

        textView.delegate = context.coordinator
        textView.syntaxType = document.syntaxType
        textView.autoPairEnabled = settings.autoPair
        textView.onDropFileURLs = onOpenDroppedFiles

        textView.string = document.content
        // 禁用撤销注册，避免语法高亮属性污染 NSUndoManager 撤销栈
        textView.undoManager?.disableUndoRegistration()
        SyntaxHighlighter.highlight(
            textStorage: textStorage,
            syntax: document.syntaxType,
            fontSize: CGFloat(settings.fontSize),
            isDark: settings.isDarkMode
        )
        textView.undoManager?.enableUndoRegistration()

        scrollView.documentView = textView

        let ruler = LineNumberRulerView(scrollView: scrollView)
        ruler.fontSize = CGFloat(settings.fontSize)
        ruler.isDarkMode = settings.isDarkMode
        ruler.updateThicknessIfNeeded()
        scrollView.verticalRulerView = ruler
        scrollView.hasVerticalRuler = settings.showLineNumbers
        scrollView.rulersVisible = settings.showLineNumbers

        context.coordinator.textView = textView
        context.coordinator.scrollView = scrollView
        context.coordinator.ruler = ruler

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView,
              let textStorage = textView.textStorage else { return }

        context.coordinator.parent = self
        textView.syntaxType = document.syntaxType
        textView.autoPairEnabled = settings.autoPair
        textView.onDropFileURLs = onOpenDroppedFiles
        textView.insertionPointColor = settings.isDarkMode ? .white : .black

        // 自动换行状态同步
        if let container = textView.textContainer {
            let wrapChanged = container.widthTracksTextView != settings.wordWrap
            if wrapChanged {
                container.widthTracksTextView = settings.wordWrap
                textView.isHorizontallyResizable = !settings.wordWrap
                scrollView.hasHorizontalScroller = !settings.wordWrap
                if settings.wordWrap {
                    container.containerSize = NSSize(width: scrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
                    textView.frame.size.width = scrollView.contentSize.width
                } else {
                    container.containerSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
                }
            }
        }

        // 行号显示同步
        scrollView.hasVerticalRuler = settings.showLineNumbers
        scrollView.rulersVisible = settings.showLineNumbers
        if let ruler = context.coordinator.ruler {
            ruler.fontSize = CGFloat(settings.fontSize)
            ruler.isDarkMode = settings.isDarkMode
            ruler.updateThicknessIfNeeded()
        }

        // 外部变更内容时同步（IME 组合输入期间绝对不打断）
        if !textView.hasMarkedText() {
            if textView.string != document.content && !context.coordinator.isEditingFromUser {
                let selected = textView.selectedRange()
                textView.string = document.content
                let clamped = NSRange(location: min(selected.location, textView.string.count), length: 0)
                textView.setSelectedRange(clamped)
                textView.undoManager?.disableUndoRegistration()
                SyntaxHighlighter.highlight(
                    textStorage: textStorage,
                    syntax: document.syntaxType,
                    fontSize: CGFloat(settings.fontSize),
                    isDark: settings.isDarkMode
                )
                textView.undoManager?.enableUndoRegistration()
                context.coordinator.ruler?.needsDisplay = true
            } else if context.coordinator.lastFontSize != settings.fontSize
                        || context.coordinator.lastDarkMode != settings.isDarkMode
                        || context.coordinator.lastSyntax != document.syntaxType {
                textView.undoManager?.disableUndoRegistration()
                SyntaxHighlighter.highlight(
                    textStorage: textStorage,
                    syntax: document.syntaxType,
                    fontSize: CGFloat(settings.fontSize),
                    isDark: settings.isDarkMode
                )
                textView.undoManager?.enableUndoRegistration()
                context.coordinator.ruler?.needsDisplay = true
            }
        }

        context.coordinator.lastFontSize = settings.fontSize
        context.coordinator.lastDarkMode = settings.isDarkMode
        context.coordinator.lastSyntax = document.syntaxType
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: CodeEditorView
        weak var textView: LiteTextView?
        weak var scrollView: NSScrollView?
        weak var ruler: LineNumberRulerView?

        var isEditingFromUser = false
        var lastFontSize: Double
        var lastDarkMode: Bool
        var lastSyntax: FileSyntaxType

        private var highlightWorkItem: DispatchWorkItem?

        init(_ parent: CodeEditorView) {
            self.parent = parent
            self.lastFontSize = parent.settings.fontSize
            self.lastDarkMode = parent.settings.isDarkMode
            self.lastSyntax = parent.document.syntaxType
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = textView else { return }

            // 若输入法正在组合拼音/候选词，暂不触发高亮和外部重绘，避免打断 IME
            if textView.hasMarkedText() {
                highlightWorkItem?.cancel()
                return
            }

            isEditingFromUser = true
            parent.document.content = textView.string
            parent.document.markDirty(true)
            isEditingFromUser = false

            ruler?.updateThicknessIfNeeded()
            ruler?.needsDisplay = true
            updateCursorPosition(textView)

            // 防抖高亮，保证输入极度跟手且不重置光标（不干扰输入法）
            highlightWorkItem?.cancel()
            let syntax = parent.document.syntaxType
            let fontSize = CGFloat(parent.settings.fontSize)
            let isDark = parent.settings.isDarkMode
            let item = DispatchWorkItem { [weak textView, weak ruler] in
                guard let textView = textView,
                      !textView.hasMarkedText(),
                      let storage = textView.textStorage else { return }
                if let undo = textView.undoManager, undo.isUndoing || undo.isRedoing {
                    undo.disableUndoRegistration()
                    SyntaxHighlighter.highlight(textStorage: storage, syntax: syntax, fontSize: fontSize, isDark: isDark)
                    undo.enableUndoRegistration()
                } else {
                    textView.undoManager?.disableUndoRegistration()
                    SyntaxHighlighter.highlight(textStorage: storage, syntax: syntax, fontSize: fontSize, isDark: isDark)
                    textView.undoManager?.enableUndoRegistration()
                }
                ruler?.updateThicknessIfNeeded()
            ruler?.needsDisplay = true
            }
            highlightWorkItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: item)
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = textView else { return }
            updateCursorPosition(textView)
            ruler?.updateThicknessIfNeeded()
            ruler?.needsDisplay = true
        }

        private func updateCursorPosition(_ textView: NSTextView) {
            let text = textView.string as NSString
            let loc = min(textView.selectedRange().location, text.length)
            let prefix = text.substring(to: loc)
            let lines = prefix.components(separatedBy: "\n")
            parent.document.cursorLine = lines.count
            parent.document.cursorColumn = (lines.last?.count ?? 0) + 1
        }
    }
}
