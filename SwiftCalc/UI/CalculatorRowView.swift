import SwiftUI
import AppKit

// MARK: - CalculatorRowView

/// View for a single calculator row: expression field on top, result below.
struct CalculatorRowView: View {

    @ObservedObject var row: CalculatorRow
    @ObservedObject var viewModel: CalculatorViewModel
    let theme: CalcTheme
    let rowHeight: CGFloat
    let isLast: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                // Expression input
                ExpressionTextField(
                    text: $row.expression,
                    isActive: row.isActive,
                    theme: theme,
                    onEnter: {
                        viewModel.insertRow(after: row.id)
                    },
                    onArrowUp: {
                        handleArrowUp()
                    },
                    onArrowDown: {
                        handleArrowDown()
                    },
                    onTab: {
                        if !viewModel.moveDown() {
                            viewModel.appendRow()
                        }
                    },
                    onShiftTab: {
                        _ = viewModel.moveUp()
                    },
                    onTextChange: { _ in
                        viewModel.expressionChanged(for: row.id)
                    },
                    onFocus: {
                        viewModel.setActiveRow(row.id)
                    },
                    onCmdShiftC: {
                        copyResult()
                    },
                    onCmdC: {
                        // If no text is selected, copy result
                        if let window = NSApp.keyWindow,
                           let fieldEditor = window.fieldEditor(false, for: nil) as? NSTextView,
                           fieldEditor.selectedRange().length > 0 {
                            return false
                        }
                        copyResult()
                        return true
                    }
                )
                .frame(height: contentAreaHeight * 0.42)

                // Result display
                HStack {
                    Spacer()
                    Text(row.displayResult)
                        .font(row.error != nil && row.error != .incompleteExpression ? .system(size: 13, weight: .medium) : theme.resultFont)
                        .foregroundColor(
                            row.error == nil ? theme.resultColor :
                            (row.error == .incompleteExpression ? theme.expressionColor : theme.errorColor)
                        )
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .frame(height: contentAreaHeight * 0.48)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, contentAreaHeight * 0.05)
            .frame(height: contentAreaHeight)

            if !isLast {
                Rectangle()
                    .fill(theme.separatorColor)
                    .frame(height: 1)
            }
        }
        .frame(height: rowHeight)
        .background(row.isActive ? theme.activeRowBackground : theme.rowBackground)
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.setActiveRow(row.id)
        }
    }

    private var contentAreaHeight: CGFloat {
        isLast ? rowHeight : max(1, rowHeight - 1)
    }

    // MARK: - Actions

    private func handleArrowUp() {
        // If current row is empty (and not the only/first row), delete it
        if viewModel.isRowEmpty(row.id),
           let idx = viewModel.rows.firstIndex(where: { $0.id == row.id }),
           idx > 0 {
            viewModel.removeRow(row.id)
        } else {
            _ = viewModel.moveUp()
        }
    }

    private func handleArrowDown() {
        if !viewModel.moveDown() {
            // Last row — try to add a new one
            viewModel.appendRow()
        }
    }

    private func copyResult() {
        if let str = viewModel.copyResultString(for: row.id) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(str, forType: .string)
        }
    }
}
