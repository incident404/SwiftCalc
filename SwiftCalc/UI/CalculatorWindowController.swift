import AppKit
import SwiftUI
import Combine

// MARK: - WindowController

/// AppKit window controller that manages the calculator window's size behavior:
/// - Height is locked to row count
/// - Only width is resizable by the user
/// - Adapts row height to screen
final class CalculatorWindowController: NSWindowController, NSWindowDelegate {

    let viewModel: CalculatorViewModel
    let layoutManager: WindowLayoutManager
    private var cancellables = Set<AnyCancellable>()
    private var isUpdatingFrame = false

    init(viewModel: CalculatorViewModel, layoutManager: WindowLayoutManager) {
        self.viewModel = viewModel
        self.layoutManager = layoutManager

        let contentView = ContentView(viewModel: viewModel, layoutManager: layoutManager)
        let hostingView = NSHostingView(rootView: contentView)

        // Calculate initial dimensions
        let screen = NSScreen.main
        layoutManager.calculateRowHeight(for: screen)

        let rowCount = viewModel.rows.count
        let contentHeight = layoutManager.contentHeight(for: rowCount)
        let width = viewModel.loadWindowWidth() ?? WindowLayoutManager.defaultWidth

        let contentRect = NSRect(x: 0, y: 0, width: width, height: contentHeight)
        let window = NSWindow(
            contentRect: contentRect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        window.contentView = hostingView
        window.title = "SwiftCalc"
        window.isReleasedWhenClosed = false
        window.backgroundColor = NSColor(CalcTheme.default.windowBackground)
        window.titlebarAppearsTransparent = false

        let initialFrame = window.frame
        window.minSize = NSSize(width: WindowLayoutManager.minimumWidth, height: initialFrame.height)
        window.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: initialFrame.height)

        // Restore position or center
        if let pos = viewModel.loadWindowPosition() {
            window.setFrameOrigin(NSPoint(x: pos.x, y: pos.y))
        } else {
            window.center()
        }

        // Disable full screen
        window.collectionBehavior.remove(.fullScreenPrimary)

        super.init(window: window)

        window.delegate = self

        // Observe row count changes to update window height
        viewModel.$rows
            .map(\.count)
            .removeDuplicates()
            .receive(on: RunLoop.main)
            .sink { [weak self] count in
                self?.updateWindowHeight(rowCount: count)
            }
            .store(in: &cancellables)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Window Height Management

    func updateWindowHeight(rowCount: Int) {
        guard let window = window, !isUpdatingFrame else { return }
        isUpdatingFrame = true
        defer { isUpdatingFrame = false }

        let contentHeight = layoutManager.contentHeight(for: rowCount)
        let currentFrame = window.frame
        let targetContentRect = NSRect(x: 0, y: 0, width: currentFrame.width, height: contentHeight)
        let targetFrame = window.frameRect(forContentRect: targetContentRect)

        var newFrame = currentFrame
        let deltaH = targetFrame.height - currentFrame.height
        newFrame.origin.y -= deltaH
        newFrame.size.height = targetFrame.height

        // Relax constraints before changing frame so AppKit doesn't clamp
        window.minSize = NSSize(width: WindowLayoutManager.minimumWidth, height: 0)
        window.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)

        window.setFrame(newFrame, display: true, animate: true)

        // Lock to new height
        window.minSize = NSSize(width: WindowLayoutManager.minimumWidth, height: targetFrame.height)
        window.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: targetFrame.height)
    }

    // MARK: - NSWindowDelegate

    func windowDidMove(_ notification: Notification) {
        saveWindowState()
    }

    func windowDidResize(_ notification: Notification) {
        saveWindowState()
    }

    func windowDidChangeScreen(_ notification: Notification) {
        guard let window = window else { return }
        layoutManager.calculateRowHeight(for: window.screen)
        updateWindowHeight(rowCount: viewModel.rows.count)
    }

    func windowWillClose(_ notification: Notification) {
        saveWindowState()
        NSApp.terminate(nil)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        saveWindowState()
        return true
    }

    private func saveWindowState() {
        guard let window = window else { return }
        viewModel.saveWindowFrame(
            width: window.frame.width,
            x: window.frame.origin.x,
            y: window.frame.origin.y
        )
    }
}
