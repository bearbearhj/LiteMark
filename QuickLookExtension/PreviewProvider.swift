import Foundation
import QuickLook
import QuickLookUI
import UniformTypeIdentifiers

@objc(LiteMarkQuickLookProvider)
final class LiteMarkQuickLookProvider: QLPreviewProvider, QLPreviewingController {

    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        let url = request.fileURL
        let ext = url.pathExtension.lowercased()
        let content = loadText(from: url)

        let html: String
        if ["md", "markdown", "mdown", "mkd", "mkdn"].contains(ext) {
            html = buildMarkdownHTML(content: content, title: url.lastPathComponent)
        } else if ["html", "htm"].contains(ext) {
            html = content
        } else {
            html = buildCodeOrTextHTML(content: content, ext: ext, title: url.lastPathComponent)
        }

        let data = Data(html.utf8)
        return QLPreviewReply(dataOfContentType: .html, contentSize: CGSize(width: 820, height: 680)) { replyToUpdate in
            replyToUpdate.stringEncoding = .utf8
            return data
        }
    }

    private func loadText(from url: URL) -> String {
        guard let data = try? Data(contentsOf: url) else {
            return "无法读取文件内容。"
        }
        let capped = data.count > 300_000 ? data.prefix(300_000) : data[...]
        let slice = Data(capped)
        if let s = String(data: slice, encoding: .utf8) { return s }
        if let s = String(data: slice, encoding: .utf16) { return s }
        let gb18030 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        if let s = String(data: slice, encoding: gb18030) { return s }
        if let s = String(data: slice, encoding: .isoLatin1) { return s }
        return "不支持的文本编码格式。"
    }

    private func escapeHTML(_ str: String) -> String {
        str.replacingOccurrences(of: "&", with: "&amp;")
           .replacingOccurrences(of: "<", with: "&lt;")
           .replacingOccurrences(of: ">", with: "&gt;")
           .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func buildCodeOrTextHTML(content: String, ext: String, title: String) -> String {
        let escaped = escapeHTML(content)
        return """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
        <meta charset="utf-8">
        <title>\(escapeHTML(title))</title>
        <style>
          :root { --bg: #ffffff; --fg: #1f2328; --muted: #6e7781; --border: rgba(0,0,0,0.08); }
          @media (prefers-color-scheme: dark) {
            :root { --bg: #1e2024; --fg: #e6e8ec; --muted: #8b949e; --border: rgba(255,255,255,0.1); }
          }
          html, body {
            margin: 0; padding: 0; background: var(--bg); color: var(--fg);
            font-family: "SF Mono", Menlo, Monaco, Consolas, monospace;
            font-size: 13px; line-height: 1.65;
          }
          .header {
            padding: 10px 20px; font-family: -apple-system, sans-serif;
            font-size: 12px; color: var(--muted); border-bottom: 1px solid var(--border);
          }
          pre { margin: 0; padding: 18px 22px; white-space: pre-wrap; word-wrap: break-word; font-family: inherit; }
        </style>
        </head>
        <body>
          <div class="header">\(escapeHTML(title)) · \(ext.isEmpty ? "TEXT" : ext.uppercased())</div>
          <pre>\(escaped)</pre>
        </body>
        </html>
        """
    }

    // MARK: - 纯 Swift 静态 Markdown -> HTML 转换（不依赖 JS，100% 兼容 Quick Look 沙盒）

    private func renderInline(_ text: String) -> String {
        var codeSpans: [String] = []
        var working = text

        // 提取行内代码
        if let codeRegex = try? NSRegularExpression(pattern: "`([^`]+)`") {
            let ns = working as NSString
            let matches = codeRegex.matches(in: working, range: NSRange(location: 0, length: ns.length))
            var result = ""
            var lastEnd = 0
            for m in matches {
                result += ns.substring(with: NSRange(location: lastEnd, length: m.range.location - lastEnd))
                let code = ns.substring(with: m.range(at: 1))
                let idx = codeSpans.count
                codeSpans.append("<code>\(escapeHTML(code))</code>")
                result += "\u{0000}CODE\(idx)\u{0000}"
                lastEnd = NSMaxRange(m.range)
            }
            result += ns.substring(from: lastEnd)
            working = result
        }

        working = escapeHTML(working)

        // 过滤危险伪协议链接与图片
        working = sanitizeDangerousSchemes(working)
        // 图片 ![alt](url)
        working = replaceRegex(working, pattern: #"!\[([^\]]*)\]\(([^)\s]+)\)"#, template: "<img src=\"$2\" alt=\"$1\" style=\"max-width:100%\">")
        // 链接 [text](url)
        working = replaceRegex(working, pattern: #"\[([^\]]+)\]\(([^)\s]+)\)"#, template: "<a href=\"$2\">$1</a>")
        // 粗体 / 斜体 / 删除线
        working = replaceRegex(working, pattern: #"\*\*(.+?)\*\*"#, template: "<strong>$1</strong>")
        working = replaceRegex(working, pattern: #"__(.+?)__"#, template: "<strong>$1</strong>")
        working = replaceRegex(working, pattern: #"\*([^*\n]+?)\*"#, template: "<em>$1</em>")
        working = replaceRegex(working, pattern: #"~~(.+?)~~"#, template: "<del>$1</del>")

        for (idx, span) in codeSpans.enumerated() {
            working = working.replacingOccurrences(of: "\u{0000}CODE\(idx)\u{0000}", with: span)
        }
        return working
    }

    private func sanitizeDangerousSchemes(_ input: String) -> String {
        replaceRegex(input, pattern: #"\(\s*(javascript|vbscript|data:text/html)\s*:[^)]*\)"#, template: "(#)")
    }

    private func replaceRegex(_ input: String, pattern: String, template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return input }
        return regex.stringByReplacingMatches(in: input, range: NSRange(location: 0, length: (input as NSString).length), withTemplate: template)
    }

    private func markdownToHTMLBody(_ md: String) -> String {
        let lines = md.replacingOccurrences(of: "\r\n", with: "\n")
                      .replacingOccurrences(of: "\r", with: "\n")
                      .components(separatedBy: "\n")
        var out: [String] = []
        var i = 0

        while i < lines.count {
            let line = lines[i]
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // 围栏代码块
            if trimmed.hasPrefix("```") {
                var codeLines: [String] = []
                i += 1
                while i < lines.count && !lines[i].trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                    codeLines.append(lines[i])
                    i += 1
                }
                i += 1
                out.append("<pre><code>\(escapeHTML(codeLines.joined(separator: "\n")))</code></pre>")
                continue
            }

            if trimmed.isEmpty {
                i += 1
                continue
            }

            // 分割线
            if trimmed == "---" || trimmed == "***" || trimmed == "___" {
                out.append("<hr>")
                i += 1
                continue
            }

            // 标题
            if line.hasPrefix("#") {
                var level = 0
                for ch in line where ch == "#" { level += 1 }
                if level >= 1 && level <= 6 && line.dropFirst(level).first == " " {
                    let text = String(line.dropFirst(level + 1))
                    out.append("<h\(level)>\(renderInline(text))</h\(level)>")
                    i += 1
                    continue
                }
            }

            // 表格
            if i + 1 < lines.count && line.contains("|") && lines[i + 1].contains("---") && lines[i + 1].contains("|") {
                let splitRow: (String) -> [String] = { row in
                    var s = row.trimmingCharacters(in: .whitespaces)
                    if s.hasPrefix("|") { s.removeFirst() }
                    if s.hasSuffix("|") { s.removeLast() }
                    return s.components(separatedBy: "|").map { $0.trimmingCharacters(in: .whitespaces) }
                }
                let headers = splitRow(line)
                var html = "<table><thead><tr>"
                for h in headers { html += "<th>\(renderInline(h))</th>" }
                html += "</tr></thead><tbody>"
                i += 2
                while i < lines.count && lines[i].contains("|") && !lines[i].trimmingCharacters(in: .whitespaces).isEmpty {
                    let row = splitRow(lines[i])
                    html += "<tr>"
                    for idx in 0..<headers.count {
                        let cell = idx < row.count ? row[idx] : ""
                        html += "<td>\(renderInline(cell))</td>"
                    }
                    html += "</tr>"
                    i += 1
                }
                html += "</tbody></table>"
                out.append(html)
                continue
            }

            // 引用块
            if line.hasPrefix(">") {
                var qLines: [String] = []
                while i < lines.count && lines[i].hasPrefix(">") {
                    var q = String(lines[i].dropFirst())
                    if q.hasPrefix(" ") { q.removeFirst() }
                    qLines.append(q)
                    i += 1
                }
                out.append("<blockquote>\(markdownToHTMLBody(qLines.joined(separator: "\n")))</blockquote>")
                continue
            }

            // 列表
            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || trimmed.hasPrefix("+ ") || trimmed.range(of: #"^\d+\.\s+"#, options: .regularExpression) != nil {
                let isOrdered = trimmed.range(of: #"^\d+\.\s+"#, options: .regularExpression) != nil
                let tag = isOrdered ? "ol" : "ul"
                var html = "<\(tag)>"
                while i < lines.count {
                    let t = lines[i].trimmingCharacters(in: .whitespaces)
                    if t.hasPrefix("- [ ] ") || t.hasPrefix("- [x] ") || t.hasPrefix("- [X] ") {
                        let checked = t.hasPrefix("- [x] ") || t.hasPrefix("- [X] ")
                        let body = String(t.dropFirst(6))
                        html += "<li class=\"task-item\"><input type=\"checkbox\"\(checked ? " checked" : "") disabled> \(renderInline(body))</li>"
                    } else if t.hasPrefix("- ") || t.hasPrefix("* ") || t.hasPrefix("+ ") {
                        html += "<li>\(renderInline(String(t.dropFirst(2))))</li>"
                    } else if let r = t.range(of: #"^\d+\.\s+"#, options: .regularExpression) {
                        html += "<li>\(renderInline(String(t[r.upperBound...])))</li>"
                    } else {
                        break
                    }
                    i += 1
                }
                html += "</\(tag)>"
                out.append(html)
                continue
            }

            // 段落
            var pLines: [String] = []
            while i < lines.count {
                let cur = lines[i]
                let ct = cur.trimmingCharacters(in: .whitespaces)
                if ct.isEmpty || ct.hasPrefix("```") || cur.hasPrefix("#") || cur.hasPrefix(">")
                    || ct.hasPrefix("- ") || ct.hasPrefix("* ") || ct.hasPrefix("+ ") {
                    break
                }
                pLines.append(renderInline(cur))
                i += 1
            }
            out.append("<p>\(pLines.joined(separator: "<br>"))</p>")
        }

        return out.joined(separator: "\n")
    }

    private func buildMarkdownHTML(content: String, title: String) -> String {
        let bodyHTML = markdownToHTMLBody(content)
        return """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
        <meta charset="utf-8">
        <title>\(escapeHTML(title))</title>
        <style>
          :root {
            --bg: #ffffff; --fg: #24292f; --heading: #1f2328; --muted: #57606a;
            --border: rgba(0,0,0,0.12); --code-bg: rgba(175,184,193,0.22);
            --pre-bg: rgba(0,0,0,0.04); --quote-border: #0969da; --link: #0969da;
          }
          @media (prefers-color-scheme: dark) {
            :root {
              --bg: #1e2024; --fg: #e6e8ec; --heading: #ffffff; --muted: #8b949e;
              --border: rgba(255,255,255,0.12); --code-bg: rgba(255,255,255,0.09);
              --pre-bg: rgba(0,0,0,0.28); --quote-border: #58a6ff; --link: #6cb6ff;
            }
          }
          html, body {
            margin: 0; padding: 0; background: var(--bg); color: var(--fg);
            font-family: -apple-system, BlinkMacSystemFont, "PingFang SC", sans-serif;
            font-size: 14px; line-height: 1.72;
          }
          #preview { max-width: 820px; margin: 0 auto; padding: 24px 28px 40px; word-wrap: break-word; }
          h1,h2,h3,h4,h5,h6 { color: var(--heading); font-weight: 600; margin: 1.3em 0 0.55em; line-height: 1.35; }
          h1 { font-size: 1.8em; border-bottom: 1px solid var(--border); padding-bottom: 0.25em; }
          h2 { font-size: 1.4em; border-bottom: 1px solid var(--border); padding-bottom: 0.2em; }
          #preview > :first-child { margin-top: 0; }
          a { color: var(--link); text-decoration: none; }
          code { font-family: "SF Mono", Menlo, monospace; font-size: 0.88em; background: var(--code-bg); padding: 0.15em 0.4em; border-radius: 4px; }
          pre { background: var(--pre-bg); border: 1px solid var(--border); border-radius: 8px; padding: 12px 16px; overflow-x: auto; white-space: pre-wrap; word-wrap: break-word; }
          pre code { background: transparent; padding: 0; }
          blockquote { margin: 1em 0; padding: 0.4em 1em; color: var(--muted); border-left: 3px solid var(--quote-border); }
          table { border-collapse: collapse; width: 100%; margin: 1em 0; }
          th, td { border: 1px solid var(--border); padding: 6px 10px; text-align: left; }
          th { background: var(--code-bg); }
          hr { border: none; border-top: 1px solid var(--border); margin: 1.4em 0; }
          ul, ol { padding-left: 1.5em; }
          li.task-item { list-style: none; margin-left: -1.2em; }
        </style>
        </head>
        <body>
        <div id="preview">
        \(bodyHTML)
        </div>
        </body>
        </html>
        """
    }
}
