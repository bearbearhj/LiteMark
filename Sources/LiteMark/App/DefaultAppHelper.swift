import AppKit
import UniformTypeIdentifiers

/// 8 种常用支持格式定义（支持真实系统级默认应用检测与设置）
enum SupportedFileFormat: String, CaseIterable, Identifiable {
    case markdown = "Markdown (.md)"
    case plainText = "TXT (.txt)"
    case ini = "INI / Conf (.ini)"
    case yaml = "YAML (.yaml)"
    case json = "JSON (.json)"
    case html = "HTML (.html)"
    case xml = "XML (.xml)"
    case script = "Script (.sh/.py)"

    var id: String { rawValue }

    var extensions: [String] {
        switch self {
        case .markdown: return ["md", "markdown", "mdown", "mkd"]
        case .plainText: return ["txt", "text", "log"]
        case .ini: return ["ini", "conf", "cfg", "toml", "env"]
        case .yaml: return ["yaml", "yml"]
        case .json: return ["json", "jsonc"]
        case .html: return ["html", "htm"]
        case .xml: return ["xml", "plist"]
        case .script: return ["sh", "zsh", "bash", "py", "js"]
        }
    }

    var primaryUTTypes: [UTType] {
        var types: [UTType] = []
        var seen = Set<String>()

        let explicitIDs: [String]
        switch self {
        case .markdown: explicitIDs = ["net.daringfireball.markdown"]
        case .plainText: explicitIDs = ["public.plain-text"]
        case .ini: explicitIDs = ["com.local.litemark.ini"]
        case .yaml: explicitIDs = ["public.yaml"]
        case .json: explicitIDs = ["public.json"]
        case .html: explicitIDs = ["public.html"]
        case .xml: explicitIDs = ["public.xml"]
        case .script: explicitIDs = ["public.shell-script", "public.python-script", "com.netscape.javascript-source"]
        }

        for id in explicitIDs {
            if let ut = UTType(id), seen.insert(ut.identifier).inserted {
                types.append(ut)
            }
        }
        for ext in extensions {
            if let ut = UTType(filenameExtension: ext), seen.insert(ut.identifier).inserted {
                types.append(ut)
            }
        }
        return types
    }

    /// 真实查询 macOS Launch Services 当前默认打开应用是否为 LiteMark
    var isSystemDefaultToLiteMark: Bool {
        let myAppURL = Bundle.main.bundleURL.standardizedFileURL
        guard let firstExt = extensions.first,
              let ut = primaryUTTypes.first ?? UTType(filenameExtension: firstExt),
              let defaultApp = NSWorkspace.shared.urlForApplication(toOpen: ut)?.standardizedFileURL else {
            return false
        }
        return defaultApp == myAppURL
    }
}

/// 默认应用关联助手（使用 macOS 12+ 原生 NSWorkspace API）
enum DefaultAppHelper {
    static func applyDefaultFormats(_ formats: [SupportedFileFormat], completion: @escaping (Int, [String]) -> Void) {
        let appURL = Bundle.main.bundleURL
        var targetTypes: [UTType] = []
        var seen = Set<String>()

        for fmt in formats {
            for ut in fmt.primaryUTTypes {
                if seen.insert(ut.identifier).inserted {
                    targetTypes.append(ut)
                }
            }
        }

        Task {
            var successCount = 0
            var failedDetails: [String] = []

            for utType in targetTypes {
                do {
                    try await NSWorkspace.shared.setDefaultApplication(at: appURL, toOpen: utType)
                    successCount += 1
                } catch {
                    failedDetails.append("\(utType.identifier): \(error.localizedDescription)")
                }
            }

            // 刷新 Quick Look 缓存以同步新的 UTI 关联
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/qlmanage")
            task.arguments = ["-r"]
            try? task.run()

            let finalCount = successCount
            let finalErrors = failedDetails
            await MainActor.run {
                completion(finalCount, finalErrors)
            }
        }
    }
}
