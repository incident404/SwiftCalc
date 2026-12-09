import SwiftUI
import AppKit

// MARK: - ContentView

/// Main content view showing the list of calculator rows.
struct ContentView: View {

    @ObservedObject var viewModel: CalculatorViewModel
    @ObservedObject var layoutManager: WindowLayoutManager

    private let theme = CalcTheme.default

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.rows.enumerated()), id: \.element.id) { index, row in
                CalculatorRowView(
                    row: row,
                    viewModel: viewModel,
                    theme: effectiveTheme,
                    rowHeight: layoutManager.rowHeight,
                    isLast: index == viewModel.rows.count - 1
                )
            }
        }
        .background(theme.windowBackground)
        .frame(
            minWidth: WindowLayoutManager.minimumWidth,
            maxWidth: .infinity,
            minHeight: layoutManager.contentHeight(for: viewModel.rows.count),
            maxHeight: layoutManager.contentHeight(for: viewModel.rows.count)
        )
    }

    private var effectiveTheme: CalcTheme {
        if layoutManager.scaleFactor < 1.0 {
            return theme.scaled(factor: layoutManager.scaleFactor)
        }
        return theme
    }
}
