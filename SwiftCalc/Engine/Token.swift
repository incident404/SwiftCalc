import Foundation

// MARK: - Token

/// Tokens produced by the lexer.
public enum Token: Equatable {
    case number(Decimal)
    case identifier(String)
    case plus
    case minus
    case star
    case slash
    case caret
    case percent
    case leftParen
    case rightParen
    case equals
}

// MARK: - Lexer

/// Tokenizes a mathematical expression string into a sequence of `Token`s.
public struct Lexer {

    private let input: [Character]
    private var position: Int = 0

    public init(_ string: String) {
        // Normalize commas to dots for decimal input
        self.input = Array(string.replacingOccurrences(of: ",", with: "."))
    }

    // MARK: - Public

    public mutating func tokenize() throws -> [Token] {
        var tokens: [Token] = []
        while position < input.count {
            let ch = input[position]

            if ch.isWhitespace {
                position += 1
                continue
            }

            switch ch {
            case "+": tokens.append(.plus);       position += 1
            case "-": tokens.append(.minus);      position += 1
            case "*": tokens.append(.star);       position += 1
            case "/": tokens.append(.slash);      position += 1
            case "^": tokens.append(.caret);      position += 1
            case "%": tokens.append(.percent);    position += 1
            case "(": tokens.append(.leftParen);  position += 1
            case ")": tokens.append(.rightParen); position += 1
            case "=": tokens.append(.equals);     position += 1
            default:
                if ch.isDigit || ch == "." {
                    tokens.append(try readNumber())
                } else if ch.isIdentStart {
                    tokens.append(readIdentifier())
                } else if ch.isLetter {
                    throw CalcError.nonLatinCharacter(ch)
                } else {
                    throw CalcError.invalidSymbol(ch)
                }
            }
        }
        return tokens
    }

    // MARK: - Private

    private mutating func readNumber() throws -> Token {
        var numStr = ""
        var hasDot = false
        while position < input.count {
            let ch = input[position]
            if ch.isDigit {
                numStr.append(ch)
                position += 1
            } else if ch == "." {
                if hasDot {
                    throw CalcError.syntaxError("Multiple decimal points")
                }
                hasDot = true
                numStr.append(".")
                position += 1
            } else {
                break
            }
        }
        if numStr == "." {
            throw CalcError.incompleteExpression
        }
        guard let value = Decimal(string: numStr) else {
            throw CalcError.syntaxError("Invalid number: '\(numStr)'")
        }
        return .number(value)
    }

    private mutating func readIdentifier() -> Token {
        var name = ""
        while position < input.count && input[position].isIdentContinue {
            name.append(input[position])
            position += 1
        }
        return .identifier(name)
    }
}

// MARK: - Character extensions

private extension Character {
    var isDigit: Bool { self >= "0" && self <= "9" }

    var isIdentStart: Bool {
        (self >= "a" && self <= "z") ||
        (self >= "A" && self <= "Z") ||
        self == "_"
    }

    var isIdentContinue: Bool {
        isIdentStart || isDigit
    }
}
