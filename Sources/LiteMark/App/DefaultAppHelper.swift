import AppKit
import UniformTypeIdentifiers

/// 默认应用关联助手（使用 macOS 12+ 原生 NSWorkspace API）
enum DefaultAppHelper {
    enum FormatGroup {
        case markdownOnly
        case allSupportedText

        var extensions: [String] {
            switch self {
            case .markdownOnly:
                return ["md", "markdown", "mdown", "mkd"]
            case .allSupportedText:
                return [
                    "md", "markdown", "mdown", "mkd",
                    "txt", "log", "ini", "conf", "cfg", "toml", "env",
                    "json", "yaml", "yml", "xml", "sh"
                ]
            }
        }
    }

    static func setLiteMarkAsDefault(for group: FormatGroup, completion: @escaping (Int, [String]) -> Void) {
        let appURL = Bundle.main.bundleURL
        var targetTypes: [UTType] = []
        var seenIdentifiers = Set<String>()

        // 先加入明确声明的 UTI
        let explicitIDs: [String] = (group == .markdownOnly)
            ? ["net.daringfireball.markdown"]
            : ["net.daringfireball.markdown", "com.local.litemark.ini", "public.plain-text", "public.json", "public.yaml"]

        for id in explicitIDs {
            if let ut = UTType(id), seenIdentifiers.insert(ut.identifier).inserted {
                targetTypes.append(ut)
            }
        }

        // 再按扩展名解析系统当前识别的 UTType（包括动态 UTI）
        for ext in group.extensions {
            if let ut = UTType(filenameExtension: ext), seenIdentifiers.insert(ut.identifier).inserted {
                targetTypes.append(ut)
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
