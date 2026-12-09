import AppKit
import SwiftUI

// MARK: - AppDelegate

/// Application delegate that sets up the window and menus.
class AppDelegate: NSObject, NSApplicationDelegate {

    var windowController: CalculatorWindowController?
    var viewModel: CalculatorViewModel!
    var layoutManager: WindowLayoutManager!

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel = CalculatorViewModel()
        layoutManager = WindowLayoutManager()

        windowController = CalculatorWindowController(
            viewModel: viewModel,
            layoutManager: layoutManager
        )
        windowController?.showWindow(nil)
        windowController?.window?.makeKeyAndOrderFront(nil)

        setupMenus()

        // Silently check for updates on launch
        Task { @MainActor in
            UpdateManager.shared.checkForUpdates(silent: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        viewModel.saveState()
    }

    // MARK: - Menus

    private func setupMenus() {
        let mainMenu = NSMenu()

        // App menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        let aboutItem = appMenu.addItem(withTitle: "About SwiftCalc", action: #selector(showAboutWindow(_:)), keyEquivalent: "")
        aboutItem.target = self
        let checkUpdatesItem = appMenu.addItem(withTitle: "Check for Updates...", action: #selector(checkForUpdates(_:)), keyEquivalent: "")
        checkUpdatesItem.target = self
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Hide SwiftCalc", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthersItem = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthersItem.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit SwiftCalc", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // Edit menu (standard)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(copyAction(_:)), keyEquivalent: "c")
        let copyResultItem = editMenu.addItem(withTitle: "Copy Result", action: #selector(copyResultAction(_:)), keyEquivalent: "C")
        copyResultItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // View menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "View")

        // Decimal Places submenu
        let decimalPlacesItem = NSMenuItem(title: "Decimal Places", action: nil, keyEquivalent: "")
        let decimalSubmenu = NSMenu(title: "Decimal Places")
        for i in 0...15 {
            let item = NSMenuItem(title: "\(i)", action: #selector(setDecimalPlaces(_:)), keyEquivalent: "")
            item.tag = i
            item.target = self
            item.state = (i == viewModel.decimalPlaces) ? .on : .off
            decimalSubmenu.addItem(item)
        }
        decimalPlacesItem.submenu = decimalSubmenu
        viewMenu.addItem(decimalPlacesItem)

        // Group Digits
        let groupItem = NSMenuItem(title: "Group Digits with Spaces", action: #selector(toggleGroupDigits(_:)), keyEquivalent: "")
        groupItem.target = self
        groupItem.state = viewModel.groupDigitsWithSpaces ? .on : .off
        viewMenu.addItem(groupItem)

        viewMenu.addItem(NSMenuItem.separator())

        // Appearance (reserved)
        let appearanceItem = NSMenuItem(title: "Appearance", action: nil, keyEquivalent: "")
        let appearanceSubmenu = NSMenu(title: "Appearance")
        let systemItem = NSMenuItem(title: "System", action: nil, keyEquivalent: "")
        systemItem.state = .on
        systemItem.isEnabled = false
        appearanceSubmenu.addItem(systemItem)
        let lightItem = NSMenuItem(title: "Light", action: nil, keyEquivalent: "")
        lightItem.isEnabled = false
        appearanceSubmenu.addItem(lightItem)
        let darkItem = NSMenuItem(title: "Dark", action: nil, keyEquivalent: "")
        darkItem.isEnabled = false
        appearanceSubmenu.addItem(darkItem)
        appearanceItem.submenu = appearanceSubmenu
        viewMenu.addItem(appearanceItem)

        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // Window menu
        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
    }

    // MARK: - Menu Actions

    @objc func showAboutWindow(_ sender: Any?) {
        Task { @MainActor in
            AboutWindowController.shared.showAbout()
        }
    }

    @objc func checkForUpdates(_ sender: Any?) {
        Task { @MainActor in
            UpdateManager.shared.checkForUpdates(silent: false)
        }
    }

    @objc func copyAction(_ sender: Any?) {
        if let window = NSApp.keyWindow,
           let fieldEditor = window.fieldEditor(false, for: nil) as? NSTextView,
           fieldEditor.selectedRange().length > 0 {
            fieldEditor.copy(sender)
            return
        }
        copyActiveRowResult()
    }

    @objc func copyResultAction(_ sender: Any?) {
        copyActiveRowResult()
    }

    private func copyActiveRowResult() {
        guard let activeId = viewModel.activeRowId,
              let str = viewModel.copyResultString(for: activeId) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(str, forType: .string)
    }

    @objc func setDecimalPlaces(_ sender: NSMenuItem) {
        viewModel.decimalPlaces = sender.tag
        updateDecimalPlacesMenu()
    }

    @objc func toggleGroupDigits(_ sender: NSMenuItem) {
        viewModel.groupDigitsWithSpaces.toggle()
        sender.state = viewModel.groupDigitsWithSpaces ? .on : .off
    }

    private func updateDecimalPlacesMenu() {
        guard let viewMenu = NSApp.mainMenu?.item(withTitle: "View")?.submenu,
              let decItem = viewMenu.item(withTitle: "Decimal Places"),
              let submenu = decItem.submenu else { return }

        for item in submenu.items {
            item.state = (item.tag == viewModel.decimalPlaces) ? .on : .off
        }
    }
}
