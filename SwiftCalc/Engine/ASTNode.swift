import Foundation

// MARK: - AST Node

/// Abstract Syntax Tree node for mathematical expressions.
public indirect enum ASTNode: Equatable {
    /// A literal decimal number.
    case number(Decimal)
    /// A reference to a variable by name.
    case variableRef(String)
    /// Unary negation.
    case unaryMinus(ASTNode)
    /// Postfix percentage: expr% (evaluates to expr / 100, or relative to left operand in + / -).
    case percent(ASTNode)
    /// Binary operation: left op right.
    case binaryOp(BinaryOperator, ASTNode, ASTNode)
    /// Variable assignment: name = expression. The whole row's value is the expression's value.
    case assignment(String, ASTNode)
}

/// Supported binary operators.
public enum BinaryOperator: Equatable, CustomStringConvertible {
    case add, subtract, multiply, divide, power

    public var description: String {
        switch self {
        case .add:      return "+"
        case .subtract: return "-"
        case .multiply: return "*"
        case .divide:   return "/"
        case .power:    return "^"
        }
    }
}
