import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = true
        EditorSettings.shared.applyAppearance()
        setupMainMenu()

        NotificationCenter.default.addObserver(forName: L10n.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.setupMainMenu()
            WindowManager.shared.refreshAllWindowTitles()
        }

        // 处理命令行传入的文件路径
        let args = Array(CommandLine.arguments.dropFirst()).filter { !$0.hasPrefix("-") }
        let fileURLs = args.compactMap { path -> URL? in
            let url = URL(fileURLWithPath: path)
            return FileManager.default.fileExists(atPath: url.path) ? url : nil
        }

        if !fileURLs.isEmpty {
            WindowManager.shared.openFiles(fileURLs)
        } else if WindowManager.shared.activeController == nil {
            WindowManager.shared.newWindow()
        }

        NSApp.activate(ignoringOtherApps: true)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        WindowManager.shared.openFiles(urls)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            WindowManager.shared.newWindow()
        }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if WindowManager.shared.hasAnyDirtyWindow {
            // 逐个触发窗口关闭检查
            for window in NSApp.windows where window.isVisible {
                if let shouldClose = window.delegate?.windowShouldClose?(window), !shouldClose {
                    return .terminateCancel
                }
            }
        }
        return .terminateNow
    }

    // MARK: - 菜单动作

    @objc func newDocument(_ sender: Any?) {
        WindowManager.shared.newWindow()
    }

    @objc func openDocument(_ sender: Any?) {
        WindowManager.shared.openFilePanel()
    }

    @objc func saveDocument(_ sender: Any?) {
        WindowManager.shared.activeController?.saveDocument()
    }

    @objc func saveDocumentAs(_ sender: Any?) {
        WindowManager.shared.activeController?.saveDocumentAs()
    }

    @objc func increaseFontSize(_ sender: Any?) {
        EditorSettings.shared.increaseFontSize()
    }

    @objc func decreaseFontSize(_ sender: Any?) {
        EditorSettings.shared.decreaseFontSize()
    }

    @objc func resetFontSize(_ sender: Any?) {
        EditorSettings.shared.resetFontSize()
    }

    @objc func toggleDarkMode(_ sender: Any?) {
        EditorSettings.shared.isDarkMode.toggle()
    }

    @objc func selectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let lang = AppLanguage(rawValue: raw) else { return }
        L10n.shared.currentLanguage = lang
        setupMainMenu()
        WindowManager.shared.refreshAllWindowTitles()
    }

    @objc func setEditorOnlyMode(_ sender: Any?) {
        WindowManager.shared.activeController?.docState.viewMode = .editorOnly
    }

    @objc func setSplitMode(_ sender: Any?) {
        guard let doc = WindowManager.shared.activeController?.docState, doc.syntaxType.supportsPreview else { return }
        doc.viewMode = .split
    }

    @objc func setPreviewOnlyMode(_ sender: Any?) {
        guard let doc = WindowManager.shared.activeController?.docState, doc.syntaxType.supportsPreview else { return }
        doc.viewMode = .previewOnly
    }

    // MARK: - 构建原生多语言菜单栏

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // 1. 应用菜单
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenuItem.submenu = appMenu
        appMenu.addItem(withTitle: L10n.tr("menu.about"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.tr("menu.hide"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: L10n.tr("menu.hideOthers"), action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: L10n.tr("menu.showAll"), action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L10n.tr("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        // 2. 文件菜单
        let fileMenuItem = NSMenuItem()
        mainMenu.addItem(fileMenuItem)
        let fileMenu = NSMenu(title: L10n.tr("menu.file"))
        fileMenuItem.submenu = fileMenu
        fileMenu.addItem(withTitle: L10n.tr("menu.file.new"), action: #selector(newDocument(_:)), keyEquivalent: "n")
        fileMenu.addItem(withTitle: L10n.tr("menu.file.open"), action: #selector(openDocument(_:)), keyEquivalent: "o")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: L10n.tr("menu.file.close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileMenu.addItem(withTitle: L10n.tr("menu.file.save"), action: #selector(saveDocument(_:)), keyEquivalent: "s")
        let saveAs = fileMenu.addItem(withTitle: L10n.tr("menu.file.saveAs"), action: #selector(saveDocumentAs(_:)), keyEquivalent: "s")
        saveAs.keyEquivalentModifierMask = [.command, .shift]

        // 3. 编辑菜单
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: L10n.tr("menu.edit"))
        editMenuItem.submenu = editMenu
        editMenu.addItem(withTitle: L10n.tr("menu.edit.undo"), action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: L10n.tr("menu.edit.redo"), action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: L10n.tr("menu.edit.cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L10n.tr("menu.edit.copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L10n.tr("menu.edit.paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: L10n.tr("menu.edit.selectAll"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        let findItem = editMenu.addItem(withTitle: L10n.tr("menu.edit.find"), action: #selector(NSTextView.performFindPanelAction(_:)), keyEquivalent: "f")
        findItem.tag = Int(NSFindPanelAction.showFindPanel.rawValue)

        // 4. 视图菜单
        let viewMenuItem = NSMenuItem()
        mainMenu.addItem(viewMenuItem)
        let viewMenu = NSMenu(title: L10n.tr("menu.view"))
        viewMenuItem.submenu = viewMenu
        viewMenu.addItem(withTitle: L10n.tr("menu.view.editorOnly"), action: #selector(setEditorOnlyMode(_:)), keyEquivalent: "1")
        viewMenu.addItem(withTitle: L10n.tr("menu.view.split"), action: #selector(setSplitMode(_:)), keyEquivalent: "2")
        viewMenu.addItem(withTitle: L10n.tr("menu.view.previewOnly"), action: #selector(setPreviewOnlyMode(_:)), keyEquivalent: "3")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: L10n.tr("menu.view.zoomIn"), action: #selector(increaseFontSize(_:)), keyEquivalent: "+")
        viewMenu.addItem(withTitle: L10n.tr("menu.view.zoomOut"), action: #selector(decreaseFontSize(_:)), keyEquivalent: "-")
        viewMenu.addItem(withTitle: L10n.tr("menu.view.zoomReset"), action: #selector(resetFontSize(_:)), keyEquivalent: "0")
        viewMenu.addItem(.separator())
        let darkItem = viewMenu.addItem(withTitle: L10n.tr("menu.view.toggleDark"), action: #selector(toggleDarkMode(_:)), keyEquivalent: "d")
        darkItem.keyEquivalentModifierMask = [.command, .shift]

        viewMenu.addItem(.separator())
        let langMenuItem = NSMenuItem(title: L10n.tr("menu.view.language"), action: nil, keyEquivalent: "")
        let langSubmenu = NSMenu(title: L10n.tr("menu.view.language"))
        for lang in AppLanguage.allCases {
            let item = NSMenuItem(title: lang.menuTitle, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.representedObject = lang.rawValue
            item.state = (L10n.shared.currentLanguage == lang) ? .on : .off
            langSubmenu.addItem(item)
        }
        langMenuItem.submenu = langSubmenu
        viewMenu.addItem(langMenuItem)

        // 5. 窗口菜单（支持系统原生标签合并）
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: L10n.tr("menu.window"))
        windowMenuItem.submenu = windowMenu
        windowMenu.addItem(withTitle: L10n.tr("menu.window.minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: L10n.tr("menu.window.zoom"), action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: L10n.tr("menu.window.bringAllToFront"), action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
