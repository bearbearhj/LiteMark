import AppKit
import WebKit

/// 另存为支持的文档格式
enum ExportDocumentFormat: String, CaseIterable, Identifiable {
    case markdown
    case plainText
    case html
    case pdf
    case rtf
    case ini
    case json
    case yaml

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .markdown: return L10n.tr("fmt.markdown")
        case .plainText: return L10n.tr("fmt.plainText")
        case .html: return L10n.tr("fmt.html")
        case .pdf: return L10n.tr("fmt.pdf")
        case .rtf: return L10n.tr("fmt.rtf")
        case .ini: return L10n.tr("fmt.ini")
        case .json: return L10n.tr("fmt.json")
        case .yaml: return L10n.tr("fmt.yaml")
        }
    }

    var fileExtension: String {
        switch self {
        case .markdown: return "md"
        case .plainText: return "txt"
        case .html: return "html"
        case .pdf: return "pdf"
        case .rtf: return "rtf"
        case .ini: return "ini"
        case .json: return "json"
        case .yaml: return "yaml"
        }
    }

    static func defaultFormat(for syntax: FileSyntaxType, url: URL?) -> ExportDocumentFormat {
        if let ext = url?.pathExtension.lowercased() {
            switch ext {
            case "md", "markdown", "mdown", "mkd": return .markdown
            case "txt", "text", "log": return .plainText
            case "html", "htm": return .html
            case "ini", "conf", "cfg": return .ini
            case "json": return .json
            case "yaml", "yml": return .yaml
            default: break
            }
        }
        switch syntax {
        case .markdown: return .markdown
        case .plainText: return .plainText
        case .rtf: return .rtf
        case .ini: return .ini
        case .html: return .html
        case .json: return .json
        case .code: return .plainText
        }
    }
}

/// 独立静默导出任务，支持多页分页 PDF / 独立 HTML / RTF
private final class ExportJob: NSObject, WKNavigationDelegate {
    private var offscreenWindow: NSWindow?
    private var webView: WKWebView?
    private let targetURL: URL
    private let exportMode: ExportDocumentFormat
    private let syntax: FileSyntaxType
    private let sourceContent: String
    private let documentTitle: String
    private let onComplete: (ExportJob, Result<Void, Error>) -> Void

    init(
        content: String,
        title: String,
        syntax: FileSyntaxType,
        format: ExportDocumentFormat,
        to url: URL,
        onComplete: @escaping (ExportJob, Result<Void, Error>) -> Void
    ) {
        self.sourceContent = content
        self.documentTitle = title
        self.syntax = syntax
        self.exportMode = format
        self.targetURL = url
        self.onComplete = onComplete
        super.init()
    }

    func start() {
        // 1. 纯文本类直接写入
        if exportMode != .html && exportMode != .pdf && exportMode != .rtf {
            do {
                try sourceContent.write(to: targetURL, atomically: true, encoding: .utf8)
                finish(.success(()))
            } catch {
                finish(.failure(error))
            }
            return
        }

        // 2. RTF 富文本导出（固定黑色文字，避免暗色模式导出白字）
        if exportMode == .rtf {
            do {
                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.lineSpacing = 4
                let attr = NSAttributedString(
                    string: sourceContent,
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
                try data.write(to: targetURL, options: .atomic)
                finish(.success(()))
            } catch {
                finish(.failure(error))
            }
            return
        }

        // 3. HTML 源码直接另存为 HTML
        if exportMode == .html && syntax == .html {
            do {
                try sourceContent.write(to: targetURL, atomically: true, encoding: .utf8)
                finish(.success(()))
            } catch {
                finish(.failure(error))
            }
            return
        }

        // 4. 创建离屏静默 WebView 进行渲染并导出完整多页 PDF 或独立 HTML
        // A4 宽度 595pt，减去左右边距 42*2=84pt，内容宽度约 511pt
        let pageWidth: CGFloat = 511
        let window = NSWindow(
            contentRect: NSRect(x: -10000, y: -10000, width: pageWidth, height: 800),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.alphaValue = 0
        window.ignoresMouseEvents = true

        let config = WKWebViewConfiguration()
        let wv = WKWebView(frame: NSRect(x: 0, y: 0, width: pageWidth, height: 800), configuration: config)
        wv.navigationDelegate = self
        window.contentView = wv

        self.offscreenWindow = window
        self.webView = wv

        // 若本身是 HTML 文件且导出为 PDF，直接渲染原 HTML
        if syntax == .html && exportMode == .pdf {
            wv.loadHTMLString(sourceContent, baseURL: nil)
            return
        }

        guard let templateURL = Bundle.module.url(forResource: "markdown_renderer", withExtension: "html") else {
            finish(.failure(NSError(domain: "LiteMark", code: 2001, userInfo: [NSLocalizedDescriptionKey: L10n.tr("export.templateMissing")])))
            return
        }
        wv.loadFileURL(templateURL, allowingReadAccessTo: templateURL.deletingLastPathComponent())
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // 如果本身就是 HTML 导出为 PDF，等待一小段时间让布局稳定后直接打印分页
        if syntax == .html && exportMode == .pdf {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.printMultiPagePDF(from: webView)
            }
            return
        }

        let contentToRender: String
        if syntax == .markdown {
            contentToRender = sourceContent
        } else {
            let lang = syntax == .json ? "json" : (syntax == .ini ? "ini" : "text")
            contentToRender = "```\(lang)\n\(sourceContent)\n```"
        }

        guard let jsonData = try? JSONEncoder().encode(contentToRender),
              let jsonString = String(data: jsonData, encoding: .utf8) else {
            finish(.failure(NSError(domain: "LiteMark", code: 2002, userInfo: [NSLocalizedDescriptionKey: L10n.tr("export.encodeFailed")])))
            return
        }

        let js = "window.updateContent(\(jsonString), false, 13.5); document.body.style.background='#ffffff';"
        webView.evaluateJavaScript(js) { [weak self] _, error in
            guard let self = self else { return }
            if let error = error {
                self.finish(.failure(error))
                return
            }

            // 等待一帧排版完成后导出
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                if self.exportMode == .html {
                    self.extractStandaloneHTML(from: webView)
                } else if self.exportMode == .pdf {
                    self.printMultiPagePDF(from: webView)
                }
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        finish(.failure(error))
    }

    private func extractStandaloneHTML(from webView: WKWebView) {
        let titleJSON = (try? String(data: JSONEncoder().encode(documentTitle), encoding: .utf8)) ?? "\"Document\""
        let js = """
        (function() {
            var styleEl = document.querySelector('style');
            var style = styleEl ? styleEl.innerHTML : '';
            var body = document.getElementById('preview').innerHTML;
            return '<!DOCTYPE html>\\n<html lang="zh-CN">\\n<head>\\n<meta charset="utf-8">\\n<title>' +
                   \(titleJSON) +
                   '</title>\\n<style>' + style + '\\nbody{background:#ffffff;}</style>\\n</head>\\n<body class="light">\\n<div id="preview">' +
                   body + '\\n</div>\\n</body>\\n</html>';
        })();
        """
        webView.evaluateJavaScript(js) { [weak self] result, error in
            guard let self = self else { return }
            if let error = error {
                self.finish(.failure(error))
                return
            }
            guard let html = result as? String else {
                self.finish(.failure(NSError(domain: "LiteMark", code: 2003, userInfo: [NSLocalizedDescriptionKey: L10n.tr("export.htmlFailed")])))
                return
            }
            do {
                try html.write(to: self.targetURL, atomically: true, encoding: .utf8)
                self.finish(.success(()))
            } catch {
                self.finish(.failure(error))
            }
        }
    }

    /// 使用纯异步 WKWebView.createPDF + CoreGraphics 矢量多页 A4 排版（绝不阻塞主线程）
    private func printMultiPagePDF(from webView: WKWebView) {
        let heightJS = "Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);"
        webView.evaluateJavaScript(heightJS) { [weak self] result, _ in
            guard let self = self else { return }
            let rawHeight = (result as? NSNumber)?.doubleValue ?? 800.0
            let fullHeight = max(200.0, ceil(rawHeight))
            let contentWidth: CGFloat = 511.28

            // 扩展 WebView 尺寸至完整文档高度，确保 createPDF 捕获全部内容
            webView.frame = NSRect(x: 0, y: 0, width: contentWidth, height: CGFloat(fullHeight))

            let pdfConfig = WKPDFConfiguration()
            pdfConfig.rect = CGRect(x: 0, y: 0, width: contentWidth, height: CGFloat(fullHeight))

            webView.createPDF(configuration: pdfConfig) { [weak self] pdfResult in
                guard let self = self else { return }
                switch pdfResult {
                case .success(let rawPDFData):
                    do {
                        let paginatedData = try self.paginateVectorPDF(rawPDFData, contentWidth: contentWidth)
                        try paginatedData.write(to: self.targetURL, options: .atomic)
                        self.finish(.success(()))
                    } catch {
                        self.finish(.failure(error))
                    }
                case .failure(let error):
                    self.finish(.failure(error))
                }
            }
        }
    }

    /// 将完整单页矢量 PDF 切分为标准多页 A4 矢量 PDF
    private func paginateVectorPDF(_ data: Data, contentWidth: CGFloat) throws -> Data {
        guard let provider = CGDataProvider(data: data as CFData),
              let srcDoc = CGPDFDocument(provider),
              let srcPage = srcDoc.page(at: 1) else {
            throw NSError(domain: "LiteMark", code: 2004, userInfo: [NSLocalizedDescriptionKey: L10n.tr("export.pdfParseFailed")])
        }

        let srcRect = srcPage.getBoxRect(.mediaBox)
        let fullHeight = srcRect.height

        let a4Width: CGFloat = 595.28
        let a4Height: CGFloat = 841.89
        let margin: CGFloat = 42.0
        let pageContentHeight = a4Height - margin * 2.0

        let pageCount = max(1, Int(ceil(fullHeight / pageContentHeight)))
        let outData = NSMutableData()
        var mediaBox = CGRect(x: 0, y: 0, width: a4Width, height: a4Height)

        guard let consumer = CGDataConsumer(data: outData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw NSError(domain: "LiteMark", code: 2005, userInfo: [NSLocalizedDescriptionKey: L10n.tr("export.pdfContextFailed")])
        }

        for pageIndex in 0..<pageCount {
            ctx.beginPDFPage(nil)
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.fill(mediaBox)

            ctx.saveGState()
            let clipRect = CGRect(x: margin, y: margin, width: contentWidth, height: pageContentHeight)
            ctx.clip(to: clipRect)

            let topInSource = fullHeight - CGFloat(pageIndex) * pageContentHeight
            let dy = (a4Height - margin) - topInSource
            ctx.translateBy(x: margin, y: dy)
            ctx.drawPDFPage(srcPage)
            ctx.restoreGState()

            ctx.endPDFPage()
        }
        ctx.closePDF()
        return outData as Data
    }

    private func finish(_ result: Result<Void, Error>) {
        webView?.navigationDelegate = nil
        webView = nil
        offscreenWindow?.close()
        offscreenWindow = nil
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.onComplete(self, result)
        }
    }
}

/// 导出管理器（支持多任务并发不互相干扰）
final class DocumentExporter {
    static let shared = DocumentExporter()
    private var activeJobs: [ObjectIdentifier: ExportJob] = [:]

    func export(
        content: String,
        title: String,
        syntax: FileSyntaxType,
        format: ExportDocumentFormat,
        to url: URL,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let job = ExportJob(content: content, title: title, syntax: syntax, format: format, to: url) { [weak self] finishedJob, result in
            self?.activeJobs.removeValue(forKey: ObjectIdentifier(finishedJob))
            completion(result)
        }
        activeJobs[ObjectIdentifier(job)] = job
        job.start()
    }
}
