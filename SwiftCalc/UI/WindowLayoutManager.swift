import SwiftUI
import AppKit

// MARK: - WindowLayoutManager

/// Manages window sizing: height based on row count, adaptive row height for screen.
final class WindowLayoutManager: ObservableObject {

    // MARK: - Published

    @Published var rowHeight: CGFloat = 60
    @Published var scaleFactor: CGFloat = 1.0

    // MARK: - Constants

    /// Standard comfortable row height.
    static let standardRowHeight: CGFloat = 60

    /// Minimum row height before we can't shrink further.
    static let minimumRowHeight: CGFloat = 40

    /// Approximate title bar height for standard macOS window.
    static let titleBarHeight: CGFloat = 28

    /// Vertical insets (top + bottom padding).
    static let verticalInsets: CGFloat = 0

    /// Default window width.
    static let defaultWidth: CGFloat = 320

    /// Minimum window width.
    static let minimumWidth: CGFloat = 220

    // MARK: - Computed

    /// Calculate content area height for a given number of rows.
    func contentHeight(for rowCount: Int) -> CGFloat {
        let count = CGFloat(max(1, min(rowCount, 10)))
        return rowHeight * count
    }

    /// Calculate window height for a given number of rows.
    func windowHeight(for rowCount: Int) -> CGFloat {
        let count = CGFloat(max(1, min(rowCount, 10)))
        return Self.titleBarHeight + rowHeight * count + Self.verticalInsets
    }

    /// Calculate the optimal row height for the current screen.
    func calculateRowHeight(for screen: NSScreen?) {
        guard let screen = screen else {
            rowHeight = Self.standardRowHeight
            scaleFactor = 1.0
            return
        }

        let visibleHeight = screen.visibleFrame.height
        let availableForRows = visibleHeight - Self.titleBarHeight - Self.verticalInsets
        let maxRowHeight = availableForRows / 10.0

        if maxRowHeight >= Self.standardRowHeight {
            rowHeight = Self.standardRowHeight
            scaleFactor = 1.0
        } else if maxRowHeight >= Self.minimumRowHeight {
            rowHeight = floor(maxRowHeight)
            scaleFactor = rowHeight / Self.standardRowHeight
        } else {
            rowHeight = Self.minimumRowHeight
            scaleFactor = Self.minimumRowHeight / Self.standardRowHeight
        }
    }
}
