import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case en = "en"
    case zhHans = "zh-hans"
    case zhHant = "zh-hant"

    var id: String { rawValue }

    var menuTitle: String {
        switch self {
        case .system: return L10n.tr("lang.system")
        case .en: return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        }
    }
}

/// 轻量多语言本地化助手（支持 en / zh-Hans / zh-Hant 自动跟随系统或菜单手动热切换）
final class L10n: ObservableObject {
    static let shared = L10n()
    static let didChangeNotification = Notification.Name("LiteMarkLanguageDidChange")

    @AppStorage("appLanguage") var currentLanguageRaw: String = AppLanguage.system.rawValue {
        didSet {
            reloadBundle()
            objectWillChange.send()
            NotificationCenter.default.post(name: L10n.didChangeNotification, object: nil)
        }
    }

    var currentLanguage: AppLanguage {
        get { AppLanguage(rawValue: currentLanguageRaw) ?? .system }
        set { currentLanguageRaw = newValue.rawValue }
    }

    private var activeBundle: Bundle = .module

    private init() {
        reloadBundle()
    }

    private func reloadBundle() {
        let folder: String
        switch currentLanguage {
        case .en:
            folder = "en"
        case .zhHans:
            folder = "zh-hans"
        case .zhHant:
            folder = "zh-hant"
        case .system:
            let preferred = Locale.preferredLanguages.first?.lowercased() ?? "en"
            if preferred.hasPrefix("zh-hant") || preferred.hasPrefix("zh-tw") || preferred.hasPrefix("zh-hk") || preferred.hasPrefix("zh-mo") {
                folder = "zh-hant"
            } else if preferred.hasPrefix("zh") {
                folder = "zh-hans"
            } else {
                folder = "en"
            }
        }

        if let path = Bundle.module.path(forResource: folder, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            activeBundle = bundle
        } else {
            activeBundle = .module
        }
    }

    static func tr(_ key: String) -> String {
        shared.activeBundle.localizedString(forKey: key, value: key, table: nil)
    }

    static func tr(_ key: String, _ args: CVarArg...) -> String {
        let format = tr(key)
        return String(format: format, arguments: args)
    }
}
