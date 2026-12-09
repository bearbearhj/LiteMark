import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = true
        EditorSettings.shared.applyAppearance()
        setupMainMenu()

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

    // MARK: - 构建原生中文菜单栏

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // 1. 应用菜单
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenuItem.submenu = appMenu
        appMenu.addItem(withTitle: "关于 LiteMark", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏 LiteMark", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "隐藏其他", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "显示全部", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出 LiteMark", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        // 2. 文件菜单
        let fileMenuItem = NSMenuItem()
        mainMenu.addItem(fileMenuItem)
        let fileMenu = NSMenu(title: "文件")
        fileMenuItem.submenu = fileMenu
        fileMenu.addItem(withTitle: "新建窗口", action: #selector(newDocument(_:)), keyEquivalent: "n")
        fileMenu.addItem(withTitle: "打开…", action: #selector(openDocument(_:)), keyEquivalent: "o")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        fileMenu.addItem(withTitle: "保存", action: #selector(saveDocument(_:)), keyEquivalent: "s")
        let saveAs = fileMenu.addItem(withTitle: "另存为…", action: #selector(saveDocumentAs(_:)), keyEquivalent: "s")
        saveAs.keyEquivalentModifierMask = [.command, .shift]

        // 3. 编辑菜单
        let editMenuItem = NSMenuItem()
        mainMenu.addItem(editMenuItem)
        let editMenu = NSMenu(title: "编辑")
        editMenuItem.submenu = editMenu
        editMenu.addItem(withTitle: "撤销", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: "重做", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "拷贝", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        let findItem = editMenu.addItem(withTitle: "查找…", action: #selector(NSTextView.performFindPanelAction(_:)), keyEquivalent: "f")
        findItem.tag = Int(NSFindPanelAction.showFindPanel.rawValue)

        // 4. 视图菜单
        let viewMenuItem = NSMenuItem()
        mainMenu.addItem(viewMenuItem)
        let viewMenu = NSMenu(title: "视图")
        viewMenuItem.submenu = viewMenu
        viewMenu.addItem(withTitle: "仅编辑模式", action: #selector(setEditorOnlyMode(_:)), keyEquivalent: "1")
        viewMenu.addItem(withTitle: "分栏预览模式", action: #selector(setSplitMode(_:)), keyEquivalent: "2")
        viewMenu.addItem(withTitle: "仅预览模式", action: #selector(setPreviewOnlyMode(_:)), keyEquivalent: "3")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "放大字体", action: #selector(increaseFontSize(_:)), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "缩小字体", action: #selector(decreaseFontSize(_:)), keyEquivalent: "-")
        viewMenu.addItem(withTitle: "重置字体大小", action: #selector(resetFontSize(_:)), keyEquivalent: "0")
        viewMenu.addItem(.separator())
        let darkItem = viewMenu.addItem(withTitle: "切换暗色/浅色外观", action: #selector(toggleDarkMode(_:)), keyEquivalent: "d")
        darkItem.keyEquivalentModifierMask = [.command, .shift]

        // 5. 窗口菜单（支持系统原生标签合并）
        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "窗口")
        windowMenuItem.submenu = windowMenu
        windowMenu.addItem(withTitle: "最小化", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "缩放", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "前置全部窗口", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = mainMenu
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
