import Foundation
import Combine

// MARK: - CalculatorRow

/// Observable model for a single calculator row.
final class CalculatorRow: ObservableObject, Identifiable {
    let id: UUID
    @Published var expression: String
    @Published var displayResult: String = "0"
    @Published var error: CalcError? = nil
    @Published var isActive: Bool = false

    /// Raw Decimal result for copying (without formatting).
    var rawResult: Decimal? = Decimal(0)

    init(id: UUID = UUID(), expression: String = "") {
        self.id = id
        self.expression = expression
    }
}

// MARK: - CalculatorViewModel

/// Main view model managing all calculator state.
final class CalculatorViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published var rows: [CalculatorRow] = []
    @Published var activeRowId: UUID?
    @Published var decimalPlaces: Int = 6
    @Published var groupDigitsWithSpaces: Bool = false

    // MARK: - Private

    private let variableManager = VariableManager()
    private let persistence: PersistenceManager
    private var cancellables = Set<AnyCancellable>()
    private var formatter: ResultFormatter

    // MARK: - Constants

    static let minRows = 1
    static let maxRows = 10

    // MARK: - Init

    init(persistence: PersistenceManager = PersistenceManager()) {
        self.persistence = persistence
        self.formatter = ResultFormatter(maxDecimalPlaces: 6, groupDigitsWithSpaces: false)
        loadState()
        setupObservers()
    }

    // MARK: - State Management

    private func loadState() {
        if let places = persistence.loadDecimalPlaces() {
            decimalPlaces = min(max(places, 0), 15)
        }
        groupDigitsWithSpaces = persistence.loadGroupDigits()
        formatter = ResultFormatter(maxDecimalPlaces: decimalPlaces, groupDigitsWithSpaces: groupDigitsWithSpaces)

        if let savedRows = persistence.loadRows(), !savedRows.isEmpty {
            rows = savedRows.map { CalculatorRow(id: $0.id, expression: $0.expression) }
            if let savedActiveId = persistence.loadActiveRowId(),
               rows.contains(where: { $0.id == savedActiveId }) {
                activeRowId = savedActiveId
            } else {
                activeRowId = rows.first?.id
            }
        } else {
            // First launch: one empty row
            let row = CalculatorRow()
            rows = [row]
            activeRowId = row.id
        }

        recalculateAll()
        updateActiveFlags()
    }

    func saveState() {
        let saved = rows.map { SavedRow(id: $0.id, expression: $0.expression) }
        persistence.saveRows(saved)
        persistence.saveActiveRowId(activeRowId)
        persistence.saveDecimalPlaces(decimalPlaces)
        persistence.saveGroupDigits(groupDigitsWithSpaces)
    }

    func saveWindowFrame(width: CGFloat, x: CGFloat, y: CGFloat) {
        persistence.saveWindowFrame(width: width, x: x, y: y)
    }

    func loadWindowWidth() -> CGFloat? {
        persistence.loadWindowWidth()
    }

    func loadWindowPosition() -> (x: CGFloat, y: CGFloat)? {
        persistence.loadWindowPosition()
    }

    // MARK: - Observers

    private func setupObservers() {
        // Observe changes to formatting settings
        $decimalPlaces
            .dropFirst()
            .sink { [weak self] places in
                guard let self = self else { return }
                self.formatter = ResultFormatter(
                    maxDecimalPlaces: places,
                    groupDigitsWithSpaces: self.groupDigitsWithSpaces
                )
                self.reformatAllResults()
                self.saveState()
            }
            .store(in: &cancellables)

        $groupDigitsWithSpaces
            .dropFirst()
            .sink { [weak self] enabled in
                guard let self = self else { return }
                self.formatter = ResultFormatter(
                    maxDecimalPlaces: self.decimalPlaces,
                    groupDigitsWithSpaces: enabled
                )
                self.reformatAllResults()
                self.saveState()
            }
            .store(in: &cancellables)
    }

    // MARK: - Expression Changed

    /// Called when a row's expression text changes.
    func expressionChanged(for rowId: UUID) {
        recalculateAll()
        saveState()
    }

    // MARK: - Recalculation

    func recalculateAll() {
        let inputs = rows.map { RowInput(id: $0.id, expression: $0.expression) }
        let results = variableManager.recalculateAll(rows: inputs)

        for result in results {
            guard let row = rows.first(where: { $0.id == result.id }) else { continue }
            switch result.result {
            case .success(let value):
                row.rawResult = value
                row.error = nil
                row.displayResult = formatter.displayString(from: value)
            case .failure(let error):
                row.rawResult = nil
                row.error = error
                if case .emptyExpression = error {
                    row.displayResult = "0"
                    row.error = nil
                } else if case .incompleteExpression = error {
                    row.displayResult = "..."
                } else {
                    row.displayResult = error.description
                }
            }
            row.objectWillChange.send()
        }
    }

    private func reformatAllResults() {
        for row in rows {
            if let value = row.rawResult {
                row.displayResult = formatter.displayString(from: value)
                row.objectWillChange.send()
            }
        }
    }

    // MARK: - Row Management

    /// Insert a new row after the given row.
    /// Returns the new row's ID, or nil if max rows reached.
    @discardableResult
    func insertRow(after rowId: UUID) -> UUID? {
        guard rows.count < Self.maxRows else { return nil }
        guard let idx = rows.firstIndex(where: { $0.id == rowId }) else { return nil }

        let newRow = CalculatorRow()
        rows.insert(newRow, at: idx + 1)
        setActiveRow(newRow.id)
        recalculateAll()
        saveState()
        return newRow.id
    }

    /// Insert a new row at the end.
    @discardableResult
    func appendRow() -> UUID? {
        guard rows.count < Self.maxRows else { return nil }
        let newRow = CalculatorRow()
        rows.append(newRow)
        setActiveRow(newRow.id)
        recalculateAll()
        saveState()
        return newRow.id
    }

    /// Remove a row by ID. Returns true if removed.
    @discardableResult
    func removeRow(_ rowId: UUID) -> Bool {
        guard rows.count > Self.minRows else { return false }
        guard let idx = rows.firstIndex(where: { $0.id == rowId }) else { return false }

        rows.remove(at: idx)
        // Move focus to the row above (or first row)
        let newActiveIdx = max(0, idx - 1)
        if newActiveIdx < rows.count {
            setActiveRow(rows[newActiveIdx].id)
        }
        recalculateAll()
        saveState()
        return true
    }

    /// Check if a row is empty (blank or whitespace only).
    func isRowEmpty(_ rowId: UUID) -> Bool {
        guard let row = rows.first(where: { $0.id == rowId }) else { return true }
        return row.expression.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Navigation

    func setActiveRow(_ rowId: UUID) {
        activeRowId = rowId
        updateActiveFlags()
        saveState()
    }

    func activeRowIndex() -> Int? {
        guard let id = activeRowId else { return nil }
        return rows.firstIndex(where: { $0.id == id })
    }

    func moveUp() -> Bool {
        guard let idx = activeRowIndex(), idx > 0 else { return false }
        setActiveRow(rows[idx - 1].id)
        return true
    }

    func moveDown() -> Bool {
        guard let idx = activeRowIndex() else { return false }
        if idx < rows.count - 1 {
            setActiveRow(rows[idx + 1].id)
            return true
        }
        return false
    }

    private func updateActiveFlags() {
        for row in rows {
            let shouldBeActive = row.id == activeRowId
            if row.isActive != shouldBeActive {
                row.isActive = shouldBeActive
            }
        }
    }

    // MARK: - Copy

    /// Get the result string for clipboard (no grouping).
    func copyResultString(for rowId: UUID) -> String? {
        guard let row = rows.first(where: { $0.id == rowId }),
              let value = row.rawResult else {
            return nil
        }
        return formatter.copyString(from: value)
    }
}
