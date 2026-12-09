import SwiftUI
import WebKit

struct MarkdownPreviewView: NSViewRepresentable {
    let content: String
    let syntaxType: FileSyntaxType
    let isDark: Bool
    let fontSize: Double
    var baseURL: URL? = nil
    var rtfPreviewHTML: String? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")

        context.coordinator.webView = webView
        context.coordinator.loadInitial(
            content: content,
            syntaxType: syntaxType,
            isDark: isDark,
            fontSize: fontSize,
            baseURL: baseURL,
            rtfHTML: rtfPreviewHTML
        )
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.update(
            content: content,
            syntaxType: syntaxType,
            isDark: isDark,
            fontSize: fontSize,
            baseURL: baseURL,
            rtfHTML: rtfPreviewHTML
        )
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        private var isTemplateLoaded = false
        private var lastSyntax: FileSyntaxType = .markdown
        private var lastRTFHTML: String?
        private var pendingUpdate: (content: String, isDark: Bool, fontSize: Double)?

        func loadInitial(
            content: String,
            syntaxType: FileSyntaxType,
            isDark: Bool,
            fontSize: Double,
            baseURL: URL?,
            rtfHTML: String?
        ) {
            lastSyntax = syntaxType
            lastRTFHTML = rtfHTML

            if syntaxType == .html {
                isTemplateLoaded = false
                webView?.loadHTMLString(content, baseURL: baseURL)
                return
            }

            if syntaxType == .rtf {
                isTemplateLoaded = false
                let htmlToLoad = wrapRTFHTML(rtfHTML: rtfHTML, fallbackText: content, isDark: isDark, fontSize: fontSize)
                webView?.loadHTMLString(htmlToLoad, baseURL: baseURL)
                return
            }

            if let url = Bundle.module.url(forResource: "markdown_renderer", withExtension: "html"),
               var templateHTML = try? String(contentsOf: url, encoding: .utf8) {
                pendingUpdate = (content, isDark, fontSize)
                if let baseURL = baseURL {
                    let safeBase = baseURL.absoluteString
                        .replacingOccurrences(of: "&", with: "&amp;")
                        .replacingOccurrences(of: "\"", with: "&quot;")
                    templateHTML = templateHTML.replacingOccurrences(
                        of: "<head>",
                        with: "<head>\n<base href=\"\(safeBase)\">"
                    )
                }
                webView?.loadHTMLString(templateHTML, baseURL: baseURL)
            }
        }

        func update(
            content: String,
            syntaxType: FileSyntaxType,
            isDark: Bool,
            fontSize: Double,
            baseURL: URL?,
            rtfHTML: String?
        ) {
            if syntaxType != lastSyntax || (syntaxType == .rtf && rtfHTML != lastRTFHTML) {
                loadInitial(content: content, syntaxType: syntaxType, isDark: isDark, fontSize: fontSize, baseURL: baseURL, rtfHTML: rtfHTML)
                return
            }

            if syntaxType == .html {
                webView?.loadHTMLString(content, baseURL: baseURL)
                return
            }

            if syntaxType == .rtf {
                let htmlToLoad = wrapRTFHTML(rtfHTML: rtfHTML, fallbackText: content, isDark: isDark, fontSize: fontSize)
                webView?.loadHTMLString(htmlToLoad, baseURL: baseURL)
                return
            }

            guard isTemplateLoaded else {
                pendingUpdate = (content, isDark, fontSize)
                return
            }

            applyMarkdownJS(content: content, isDark: isDark, fontSize: fontSize)
        }

        private func wrapRTFHTML(rtfHTML: String?, fallbackText: String, isDark: Bool, fontSize: Double) -> String {
            let textColor = isDark ? "#e6e8ec" : "#24292f"
            let injectedStyle = """
            <style>
              html, body { background: transparent !important; padding: 14px 22px !important; line-height: 1.65; }
              @media (prefers-color-scheme: dark) {
                body, p, span, div, li { color: \(textColor); }
              }
            </style>
            """
            if let rtfHTML = rtfHTML, !rtfHTML.isEmpty {
                if rtfHTML.contains("</head>") {
                    return rtfHTML.replacingOccurrences(of: "</head>", with: "\(injectedStyle)</head>")
                }
                return injectedStyle + rtfHTML
            }
            let escaped = fallbackText
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
            return """
            <!DOCTYPE html><html><head><meta charset="utf-8">\(injectedStyle)</head>
            <body style="color:\(textColor);font-family:-apple-system,sans-serif;font-size:\(fontSize)px;white-space:pre-wrap;">\(escaped)</body></html>
            """
        }

        private func applyMarkdownJS(content: String, isDark: Bool, fontSize: Double) {
            guard let jsonData = try? JSONEncoder().encode(content),
                  let jsonString = String(data: jsonData, encoding: .utf8) else { return }
            let js = "window.updateContent(\(jsonString), \(isDark ? "true" : "false"), \(fontSize));"
            webView?.evaluateJavaScript(js, completionHandler: nil)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard lastSyntax != .html && lastSyntax != .rtf else { return }
            isTemplateLoaded = true
            if let pending = pendingUpdate {
                pendingUpdate = nil
                applyMarkdownJS(content: pending.content, isDark: pending.isDark, fontSize: pending.fontSize)
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url {
                NSWorkspace.shared.open(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
