import SwiftUI
import AppKit

// MARK: - ExpressionTextField

/// NSTextField wrapper that provides custom keyboard handling for calculator rows.
/// Handles Enter, arrows, Tab navigation with calculator-specific behavior.
struct ExpressionTextField: NSViewRepresentable {

    @Binding var text: String
    let isActive: Bool
    let theme: CalcTheme

    // Callbacks for keyboard actions
    var onEnter: () -> Void = {}
    var onArrowUp: () -> Void = {}
    var onArrowDown: () -> Void = {}
    var onTab: () -> Void = {}
    var onShiftTab: () -> Void = {}
    var onTextChange: (String) -> Void = { _ in }
    var onFocus: () -> Void = {}
    var onCmdShiftC: () -> Void = {}
    var onCmdC: (() -> Bool)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> CalcTextField {
        let field = CalcTextField()
        field.delegate = context.coordinator
        field.coordinator = context.coordinator
        field.stringValue = text
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = theme.expressionNSFont
        field.textColor = NSColor(theme.expressionColor)
        field.cell?.wraps = false
        field.cell?.isScrollable = true
        field.cell?.truncatesLastVisibleLine = false
        field.lineBreakMode = .byClipping
        field.isEditable = true
        field.isSelectable = true
        return field
    }

    func updateNSView(_ nsView: CalcTextField, context: Context) {
        context.coordinator.parent = self

        // Update text only if different to avoid cursor jump
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
        nsView.textColor = NSColor(theme.expressionColor)
        nsView.font = theme.expressionNSFont

        // Handle focus
        if isActive {
            DispatchQueue.main.async {
                guard let window = nsView.window else { return }
                if window.firstResponder != nsView && window.firstResponder != nsView.currentEditor() {
                    window.makeFirstResponder(nsView)
                    if let editor = window.fieldEditor(false, for: nsView) as? NSTextView {
                        editor.font = theme.expressionNSFont
                        editor.selectedRange = NSRange(location: nsView.stringValue.count, length: 0)
                    }
                }
            }
        }
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, NSTextFieldDelegate {
        var parent: ExpressionTextField

        init(_ parent: ExpressionTextField) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            parent.text = field.stringValue
            parent.onTextChange(field.stringValue)
        }

        func controlTextDidBeginEditing(_ obj: Notification) {
            parent.onFocus()
        }

        // Intercept keyboard commands while field editor (NSTextView) is active
        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            switch commandSelector {
            case #selector(NSResponder.insertNewline(_:)):
                parent.text = textView.string
                parent.onTextChange(textView.string)
                parent.onEnter()
                return true

            case #selector(NSResponder.moveUp(_:)):
                parent.text = textView.string
                parent.onTextChange(textView.string)
                parent.onArrowUp()
                return true

            case #selector(NSResponder.moveDown(_:)):
                parent.text = textView.string
                parent.onTextChange(textView.string)
                parent.onArrowDown()
                return true

            case #selector(NSResponder.insertTab(_:)):
                parent.text = textView.string
                parent.onTextChange(textView.string)
                parent.onTab()
                return true

            case #selector(NSResponder.insertBacktab(_:)):
                parent.text = textView.string
                parent.onTextChange(textView.string)
                parent.onShiftTab()
                return true

            default:
                return false
            }
        }

        // Fallback for when text field itself receives key down without field editor
        func handleKeyDown(_ event: NSEvent, in textField: CalcTextField) -> Bool {
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

            switch event.keyCode {
            case 36, 76: // Enter/Return, Numpad Enter
                parent.onEnter()
                return true

            case 126: // Arrow Up
                parent.onArrowUp()
                return true

            case 125: // Arrow Down
                parent.onArrowDown()
                return true

            case 48: // Tab
                if flags.contains(.shift) {
                    parent.onShiftTab()
                } else {
                    parent.onTab()
                }
                return true

            case 8: // C key
                if flags.contains(.command) && flags.contains(.shift) {
                    parent.onCmdShiftC()
                    return true
                }
                if flags.contains(.command) {
                    if let handler = parent.onCmdC, handler() {
                        return true
                    }
                    return false
                }
                return false

            default:
                return false
            }
        }
    }
}

// MARK: - CalcTextField

/// Custom NSTextField that intercepts key events for calculator navigation.
class CalcTextField: NSTextField {
    weak var coordinator: ExpressionTextField.Coordinator?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window = self.window, coordinator?.parent.isActive == true {
            DispatchQueue.main.async { [weak self, weak window] in
                guard let self = self, let window = window else { return }
                window.makeFirstResponder(self)
                if let editor = window.fieldEditor(false, for: self) as? NSTextView {
                    if let font = self.coordinator?.parent.theme.expressionNSFont {
                        editor.font = font
                    }
                    editor.selectedRange = NSRange(location: self.stringValue.count, length: 0)
                }
            }
        }
    }

    override func keyDown(with event: NSEvent) {
        if let coordinator = coordinator, coordinator.handleKeyDown(event, in: self) {
            return
        }
        super.keyDown(with: event)
    }

    override var acceptsFirstResponder: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        // Handle Cmd+Shift+C
        if event.keyCode == 8 && flags.contains(.command) && flags.contains(.shift) {
            coordinator?.parent.onCmdShiftC()
            return true
        }

        // Handle Cmd+C with custom logic
        if event.keyCode == 8 && flags.contains(.command) && !flags.contains(.shift) {
            if let handler = coordinator?.parent.onCmdC, handler() {
                return true
            }
        }

        return super.performKeyEquivalent(with: event)
    }
}
