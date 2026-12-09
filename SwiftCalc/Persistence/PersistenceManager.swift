import Foundation

// MARK: - Saved Row

/// A row's state for persistence.
struct SavedRow: Codable {
    let id: UUID
    let expression: String
}

// MARK: - PersistenceManager

/// Handles saving and restoring application state.
final class PersistenceManager {

    private let rowsKey = "SwiftCalc.savedRows"
    private let activeRowKey = "SwiftCalc.activeRowId"
    private let windowWidthKey = "SwiftCalc.windowWidth"
    private let windowXKey = "SwiftCalc.windowX"
    private let windowYKey = "SwiftCalc.windowY"
    private let decimalPlacesKey = "SwiftCalc.decimalPlaces"
    private let groupDigitsKey = "SwiftCalc.groupDigits"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func clearAll() {
        defaults.removeObject(forKey: rowsKey)
        defaults.removeObject(forKey: activeRowKey)
        defaults.removeObject(forKey: windowWidthKey)
        defaults.removeObject(forKey: windowXKey)
        defaults.removeObject(forKey: windowYKey)
        defaults.removeObject(forKey: decimalPlacesKey)
        defaults.removeObject(forKey: groupDigitsKey)
    }

    // MARK: - Rows

    func saveRows(_ rows: [SavedRow]) {
        if let data = try? JSONEncoder().encode(rows) {
            defaults.set(data, forKey: rowsKey)
        }
    }

    func loadRows() -> [SavedRow]? {
        guard let data = defaults.data(forKey: rowsKey),
              let rows = try? JSONDecoder().decode([SavedRow].self, from: data) else {
            return nil
        }
        return rows.isEmpty ? nil : rows
    }

    // MARK: - Active Row

    func saveActiveRowId(_ id: UUID?) {
        defaults.set(id?.uuidString, forKey: activeRowKey)
    }

    func loadActiveRowId() -> UUID? {
        guard let str = defaults.string(forKey: activeRowKey) else { return nil }
        return UUID(uuidString: str)
    }

    // MARK: - Window Position & Size

    func saveWindowFrame(width: CGFloat, x: CGFloat, y: CGFloat) {
        defaults.set(Double(width), forKey: windowWidthKey)
        defaults.set(Double(x), forKey: windowXKey)
        defaults.set(Double(y), forKey: windowYKey)
    }

    func loadWindowWidth() -> CGFloat? {
        let val = defaults.double(forKey: windowWidthKey)
        return val > 0 ? CGFloat(val) : nil
    }

    func loadWindowPosition() -> (x: CGFloat, y: CGFloat)? {
        guard defaults.object(forKey: windowXKey) != nil else { return nil }
        let x = CGFloat(defaults.double(forKey: windowXKey))
        let y = CGFloat(defaults.double(forKey: windowYKey))
        return (x, y)
    }

    // MARK: - Display Settings

    func saveDecimalPlaces(_ places: Int) {
        defaults.set(places, forKey: decimalPlacesKey)
    }

    func loadDecimalPlaces() -> Int? {
        guard defaults.object(forKey: decimalPlacesKey) != nil else { return nil }
        return defaults.integer(forKey: decimalPlacesKey)
    }

    func saveGroupDigits(_ enabled: Bool) {
        defaults.set(enabled, forKey: groupDigitsKey)
    }

    func loadGroupDigits() -> Bool {
        return defaults.bool(forKey: groupDigitsKey)
    }

    // MARK: - Check first launch

    var isFirstLaunch: Bool {
        return defaults.data(forKey: rowsKey) == nil
    }
}
