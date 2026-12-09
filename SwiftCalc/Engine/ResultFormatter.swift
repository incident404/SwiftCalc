import Foundation

// MARK: - ResultFormatter

/// Formats Decimal values for display and clipboard copying.
public struct ResultFormatter {

    /// Maximum decimal places to display (0–15).
    public var maxDecimalPlaces: Int

    /// Whether to group digits with spaces.
    public var groupDigitsWithSpaces: Bool

    public init(maxDecimalPlaces: Int = 6, groupDigitsWithSpaces: Bool = false) {
        self.maxDecimalPlaces = min(max(maxDecimalPlaces, 0), 15)
        self.groupDigitsWithSpaces = groupDigitsWithSpaces
    }

    // MARK: - Display Formatting

    /// Format a Decimal for on-screen display.
    public func displayString(from value: Decimal) -> String {
        let rounded = roundDecimal(value, scale: Int16(maxDecimalPlaces))
        var str = decimalToString(rounded)

        // Strip trailing zeros after decimal point
        if str.contains(".") {
            while str.hasSuffix("0") {
                str.removeLast()
            }
            if str.hasSuffix(".") {
                str.removeLast()
            }
        }

        if groupDigitsWithSpaces {
            str = addThousandsGrouping(str)
        }

        return str
    }

    /// Format a Decimal for clipboard (no grouping, dot decimal).
    public func copyString(from value: Decimal) -> String {
        let rounded = roundDecimal(value, scale: Int16(maxDecimalPlaces))
        var str = decimalToString(rounded)

        // Strip trailing zeros
        if str.contains(".") {
            while str.hasSuffix("0") {
                str.removeLast()
            }
            if str.hasSuffix(".") {
                str.removeLast()
            }
        }

        return str
    }

    // MARK: - Helpers

    /// Convert Decimal to string without scientific notation.
    private func decimalToString(_ value: Decimal) -> String {
        // NSDecimalNumber.description gives us a full decimal string
        return NSDecimalNumber(decimal: value).description(withLocale: Locale(identifier: "en_US_POSIX"))
    }

    /// Round a Decimal to the given number of decimal places.
    private func roundDecimal(_ value: Decimal, scale: Int16) -> Decimal {
        let handler = NSDecimalNumberHandler(
            roundingMode: .plain,
            scale: scale,
            raiseOnExactness: false,
            raiseOnOverflow: false,
            raiseOnUnderflow: false,
            raiseOnDivideByZero: false
        )
        return (value as NSDecimalNumber).rounding(accordingToBehavior: handler) as Decimal
    }

    /// Insert thin spaces for thousands grouping.
    private func addThousandsGrouping(_ str: String) -> String {
        let isNegative = str.hasPrefix("-")
        let working = isNegative ? String(str.dropFirst()) : str

        let parts = working.split(separator: ".", maxSplits: 1)
        let intPart = String(parts[0])
        let decPart = parts.count > 1 ? String(parts[1]) : nil

        // Group integer part from right in groups of 3, separated by space (U+0020)
        var grouped = ""
        for (i, ch) in intPart.reversed().enumerated() {
            if i > 0 && i % 3 == 0 {
                grouped = " " + grouped
            }
            grouped = String(ch) + grouped
        }

        var result = grouped
        if let dec = decPart {
            result += "." + dec
        }
        if isNegative {
            result = "-" + result
        }
        return result
    }
}
