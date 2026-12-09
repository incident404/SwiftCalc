import Foundation

/// All calculation errors the engine can produce.
public enum CalcError: Error, Equatable, CustomStringConvertible {
    case syntaxError(String)
    case nonLatinCharacter(Character)
    case invalidSymbol(Character)
    case unknownVariable(String)
    case divisionByZero
    case duplicateVariable(String)
    case circularDependency
    case overflow
    case invalidExpression
    case emptyExpression
    case incompleteExpression

    public var description: String {
        switch self {
        case .nonLatinCharacter:          return "Latin letters only"
        case .invalidSymbol:              return "Invalid character"
        case .syntaxError:                return "Syntax error"
        case .unknownVariable(let name):  return "Unknown variable: \(name)"
        case .divisionByZero:             return "Division by zero"
        case .duplicateVariable(let name):return "Duplicate: \(name)"
        case .circularDependency:         return "Circular dependency"
        case .overflow:                   return "Overflow"
        case .invalidExpression:          return "Invalid expression"
        case .emptyExpression:            return ""
        case .incompleteExpression:       return "..."
        }
    }
}
