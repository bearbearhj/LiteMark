import SwiftUI
import AppKit

/// 单文档窗口控制器
final class DocumentWindowController: NSWindowController, NSWindowDelegate {
    let docState: DocumentState
    private weak var manager: WindowManager?

    init(document: DocumentState, manager: WindowManager) {
        self.docState = document
        self.manager = manager

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 960, height: 660),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 420, height: 320)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .visible
        window.isMovableByWindowBackground = true
        window.tabbingMode = .preferred
        window.center()

        super.init(window: window)
        window.delegate = self

        let rootView = DocumentWindowView(
            document: document,
            onOpenDroppedFiles: { [weak manager] urls in
                manager?.openFiles(urls)
            },
            onSave: { [weak self] in
                self?.saveDocument()
            },
            onOpen: { [weak manager] in
                manager?.openFilePanel()
            },
            onOpenSettings: { [weak manager] in
                manager?.openSettingsWindow()
            }
        )
        window.contentView = NSHostingView(rootView: rootView)

        document.onTitleChanged = { [weak window] title, dirty in
            window?.title = title
            window?.isDocumentEdited = dirty
        }
        window.title = document.windowTitle
        window.isDocumentEdited = document.isDirty
        if let url = document.fileURL {
            window.representedURL = url
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func saveDocument() {
        if let url = docState.fileURL {
            do {
                try docState.save(to: url)
                window?.representedURL = url
            } catch {
                showErrorAlert(error)
            }
        } else {
            saveDocumentAs()
        }
    }

    private var saveFormatPopUp: NSPopUpButton?
    private weak var activeSavePanel: NSSavePanel?

    func saveDocumentAs() {
        guard let window = self.window else { return }
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        panel.allowsOtherFileTypes = true

        let defaultFmt = ExportDocumentFormat.defaultFormat(for: docState.syntaxType, url: docState.fileURL)
        let baseName = (docState.windowTitle as NSString).deletingPathExtension
        panel.nameFieldStringValue = "\(baseName).\(defaultFmt.fileExtension)"

        // 构建底部格式选择控件
        let accessory = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 38))
        let label = NSTextField(labelWithString: L10n.tr("save.formatLabel"))
        label.frame = NSRect(x: 12, y: 9, width: 72, height: 20)
        label.alignment = .right

        let popUp = NSPopUpButton(frame: NSRect(x: 88, y: 6, width: 216, height: 26), pullsDown: false)
        for fmt in ExportDocumentFormat.allCases {
            popUp.addItem(withTitle: fmt.displayName)
        }
        if let idx = ExportDocumentFormat.allCases.firstIndex(of: defaultFmt) {
            popUp.selectItem(at: idx)
        }
        popUp.target = self
        popUp.action = #selector(saveFormatChanged(_:))

        accessory.addSubview(label)
        accessory.addSubview(popUp)
        panel.accessoryView = accessory

        self.saveFormatPopUp = popUp
        self.activeSavePanel = panel

        panel.beginSheetModal(for: window) { [weak self] response in
            guard let self = self else { return }
            let selectedIndex = self.saveFormatPopUp?.indexOfSelectedItem ?? 0
            let chosenFormat = ExportDocumentFormat.allCases[max(0, min(selectedIndex, ExportDocumentFormat.allCases.count - 1))]
            self.saveFormatPopUp = nil
            self.activeSavePanel = nil

            guard response == .OK, let url = panel.url else { return }

            // 优先根据用户最终确认的文件扩展名或下拉框判断导出格式
            let ext = url.pathExtension.lowercased()
            if ext == "pdf" || chosenFormat == .pdf {
                DocumentExporter.shared.export(
                    content: self.docState.content,
                    title: self.docState.windowTitle,
                    syntax: self.docState.syntaxType,
                    format: .pdf,
                    to: url
                ) { result in
                    if case .failure(let error) = result {
                        self.showErrorAlert(error)
                    }
                }
                return
            }

            if ext == "rtf" || chosenFormat == .rtf {
                DocumentExporter.shared.export(
                    content: self.docState.content,
                    title: self.docState.windowTitle,
                    syntax: self.docState.syntaxType,
                    format: .rtf,
                    to: url
                ) { result in
                    if case .failure(let error) = result {
                        self.showErrorAlert(error)
                    }
                }
                return
            }

            if (ext == "html" || ext == "htm" || chosenFormat == .html) && self.docState.syntaxType != .html {
                DocumentExporter.shared.export(
                    content: self.docState.content,
                    title: self.docState.windowTitle,
                    syntax: self.docState.syntaxType,
                    format: .html,
                    to: url
                ) { result in
                    if case .failure(let error) = result {
                        self.showErrorAlert(error)
                    }
                }
                return
            }

            do {
                try self.docState.save(to: url)
                let newSyntax = FileSyntaxType.detect(from: url)
                self.docState.syntaxType = newSyntax
                if !newSyntax.supportsPreview {
                    self.docState.viewMode = .editorOnly
                }
                self.window?.representedURL = url
            } catch {
                self.showErrorAlert(error)
            }
        }
    }

    @objc private func saveFormatChanged(_ sender: NSPopUpButton) {
        guard let panel = activeSavePanel else { return }
        let idx = sender.indexOfSelectedItem
        guard idx >= 0, idx < ExportDocumentFormat.allCases.count else { return }
        let fmt = ExportDocumentFormat.allCases[idx]
        let currentName = panel.nameFieldStringValue
        let baseName = (currentName as NSString).deletingPathExtension
        let safeBase = baseName.isEmpty ? L10n.tr("doc.untitled.base") : baseName
        panel.nameFieldStringValue = "\(safeBase).\(fmt.fileExtension)"
    }

    private func showErrorAlert(_ error: Error) {
        let alert = NSAlert(error: error)
        if let window = self.window {
            alert.beginSheetModal(for: window, completionHandler: nil)
        } else {
            alert.runModal()
        }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard docState.isDirty else { return true }

        let alert = NSAlert()
        alert.messageText = L10n.tr("alert.unsaved.title", docState.windowTitle)
        alert.informativeText = L10n.tr("alert.unsaved.message")
        alert.alertStyle = .warning
        alert.addButton(withTitle: L10n.tr("alert.save"))
        alert.addButton(withTitle: L10n.tr("alert.dontSave"))
        alert.addButton(withTitle: L10n.tr("alert.cancel"))

        let response = alert.runModal()
        switch response {
        case .alertFirstButtonReturn:
            if let url = docState.fileURL {
                do {
                    try docState.save(to: url)
                    return true
                } catch {
                    showErrorAlert(error)
                    return false
                }
            } else {
                saveDocumentAs()
                return false
            }
        case .alertSecondButtonReturn:
            return true
        default:
            return false
        }
    }

    func windowWillClose(_ notification: Notification) {
        manager?.removeController(self)
    }
}

/// 全局多窗口管理器
final class WindowManager: NSObject {
    static let shared = WindowManager()
    private var controllers: [DocumentWindowController] = []
    private var settingsWindow: NSWindow?

    func openSettingsWindow() {
        if let win = settingsWindow {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 550),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        win.isOpaque = false
        win.backgroundColor = .clear
        win.titlebarAppearsTransparent = true
        win.titleVisibility = .hidden
        win.isMovableByWindowBackground = true
        win.isReleasedWhenClosed = false
        win.contentView = NSHostingView(rootView: SettingsWindowView())
        win.center()
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.settingsWindow = win
    }

    var activeController: DocumentWindowController? {
        if let keyWindow = NSApp.keyWindow {
            return controllers.first { $0.window === keyWindow }
        }
        return controllers.last
    }

    @discardableResult
    func newWindow(fileURL: URL? = nil, content: String = "") -> DocumentWindowController {
        let doc = DocumentState(fileURL: fileURL, content: content)
        let controller = DocumentWindowController(document: doc, manager: self)

        // 若已有窗口，稍微错开位置
        if let lastFrame = controllers.last?.window?.frame, let win = controller.window {
            win.setFrameOrigin(NSPoint(x: lastFrame.origin.x + 24, y: lastFrame.origin.y - 24))
        }

        controllers.append(controller)
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
        return controller
    }

    func removeController(_ controller: DocumentWindowController) {
        controllers.removeAll { $0 === controller }
    }

    func openFilePanel() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.showsHiddenFiles = true
        panel.begin { [weak self] response in
            guard response == .OK else { return }
            self?.openFiles(panel.urls)
        }
    }

    func openFiles(_ urls: [URL]) {
        for url in urls {
            // 如果文件已经在某个窗口打开，直接激活该窗口
            if let existing = controllers.first(where: { $0.docState.fileURL?.standardizedFileURL == url.standardizedFileURL }) {
                existing.window?.makeKeyAndOrderFront(nil)
                continue
            }

            do {
                let loaded = try DocumentState.load(from: url)
                // 如果当前只有一个空白未修改的新窗口，则直接在其中打开
                if controllers.count == 1,
                   let first = controllers.first,
                   first.docState.fileURL == nil,
                   !first.docState.isDirty,
                   first.docState.content.isEmpty {
                    first.docState.fileURL = url
                    first.docState.encodingName = loaded.encodingName
                    first.docState.rtfPreviewHTML = loaded.rtfHTML
                    first.docState.syntaxType = FileSyntaxType.detect(from: url)
                    first.docState.viewMode = (first.docState.syntaxType == .markdown || first.docState.syntaxType == .rtf) ? .previewOnly : .editorOnly
                    first.docState.content = loaded.content
                    first.docState.markDirty(false)
                    first.window?.representedURL = url
                    first.window?.makeKeyAndOrderFront(nil)
                } else {
                    let ctrl = newWindow(fileURL: url, content: loaded.content)
                    ctrl.docState.encodingName = loaded.encodingName
                    ctrl.docState.rtfPreviewHTML = loaded.rtfHTML
                    ctrl.docState.markDirty(false)
                }
            } catch {
                let alert = NSAlert(error: error)
                alert.runModal()
            }
        }
    }

    var hasAnyDirtyWindow: Bool {
        controllers.contains { $0.docState.isDirty }
    }

    func refreshAllWindowTitles() {
        for ctrl in controllers {
            ctrl.docState.updateTitle()
        }
    }
}
