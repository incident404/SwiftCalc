import SwiftUI
import AppKit

// MARK: - Theme

/// Color and font theme for the calculator. Designed for future extensibility.
struct CalcTheme {
    let windowBackground: Color
    let rowBackground: Color
    let activeRowBackground: Color
    let expressionColor: Color
    let resultColor: Color
    let errorColor: Color
    let separatorColor: Color
    let expressionFont: Font
    let expressionNSFont: NSFont
    let resultFont: Font

    /// Default dark blue-gray theme matching reference screenshots.
    static let `default` = CalcTheme(
        windowBackground: Color(nsColor: NSColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1.0)),
        rowBackground: Color(nsColor: NSColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1.0)),
        activeRowBackground: Color(nsColor: NSColor(red: 0.22, green: 0.24, blue: 0.29, alpha: 1.0)),
        expressionColor: Color(nsColor: NSColor(red: 0.70, green: 0.72, blue: 0.76, alpha: 1.0)),
        resultColor: Color.white,
        errorColor: Color(nsColor: NSColor(red: 0.90, green: 0.45, blue: 0.40, alpha: 1.0)),
        separatorColor: Color(nsColor: NSColor(red: 0.28, green: 0.30, blue: 0.34, alpha: 1.0)),
        expressionFont: .system(size: 14, weight: .semibold),
        expressionNSFont: NSFont.systemFont(ofSize: 14, weight: .semibold),
        resultFont: .system(size: 20, weight: .medium, design: .monospaced)
    )

    /// Scaled version for small screens.
    func scaled(factor: CGFloat) -> CalcTheme {
        CalcTheme(
            windowBackground: windowBackground,
            rowBackground: rowBackground,
            activeRowBackground: activeRowBackground,
            expressionColor: expressionColor,
            resultColor: resultColor,
            errorColor: errorColor,
            separatorColor: separatorColor,
            expressionFont: .system(size: 14 * factor, weight: .semibold),
            expressionNSFont: NSFont.systemFont(ofSize: 14 * factor, weight: .semibold),
            resultFont: .system(size: 20 * factor, weight: .medium, design: .monospaced)
        )
    }
}
