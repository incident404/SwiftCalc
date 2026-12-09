import Foundation

// MARK: - Parser

/// Recursive-descent parser that builds an AST from tokens.
///
/// Grammar (precedence low→high):
///   expression     = assignment | additive
///   assignment     = IDENTIFIER '=' additive
///   additive       = multiplicative (('+' | '-') multiplicative)*
///   multiplicative = power (('*' | '/') power)*
///   power          = unary ('^' power)?          // right-associative
///   unary          = '-' unary | postfix
///   postfix        = primary '%'*
///   primary        = NUMBER | IDENTIFIER | '(' additive ')'
public struct Parser {

    private var tokens: [Token]
    private var position: Int = 0

    public init(tokens: [Token]) {
        self.tokens = tokens
    }

    // MARK: - Public

    /// Parse the token stream into a single AST node.
    public mutating func parse() throws -> ASTNode {
        if tokens.isEmpty {
            throw CalcError.emptyExpression
        }
        let node = try parseExpression()
        if position < tokens.count {
            throw CalcError.syntaxError("Unexpected token after expression")
        }
        return node
    }

    // MARK: - Grammar rules

    private mutating func parseExpression() throws -> ASTNode {
        // Check for assignment: identifier = expr
        if case .identifier(let name) = peek(), peekAt(1) == .equals {
            advance() // consume identifier
            advance() // consume '='
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            let expr = try parseAdditive()
            return .assignment(name, expr)
        }
        return try parseAdditive()
    }

    private mutating func parseAdditive() throws -> ASTNode {
        var left = try parseMultiplicative()
        while let op = peek(), (op == .plus || op == .minus) {
            advance()
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            let right = try parseMultiplicative()
            let binOp: BinaryOperator = (op == .plus) ? .add : .subtract
            left = .binaryOp(binOp, left, right)
        }
        return left
    }

    private mutating func parseMultiplicative() throws -> ASTNode {
        var left = try parsePower()
        while let op = peek(), (op == .star || op == .slash) {
            advance()
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            let right = try parsePower()
            let binOp: BinaryOperator = (op == .star) ? .multiply : .divide
            left = .binaryOp(binOp, left, right)
        }
        return left
    }

    private mutating func parsePower() throws -> ASTNode {
        let base = try parseUnary()
        if peek() == .caret {
            advance()
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            // Right-associative: recurse into parsePower
            let exponent = try parsePower()
            return .binaryOp(.power, base, exponent)
        }
        return base
    }

    private mutating func parseUnary() throws -> ASTNode {
        if peek() == .minus {
            advance()
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            let operand = try parseUnary()
            // Optimize: -number → number(negative)
            if case .number(let val) = operand {
                return .number(-val)
            }
            return .unaryMinus(operand)
        }
        return try parsePostfix()
    }

    private mutating func parsePostfix() throws -> ASTNode {
        var expr = try parsePrimary()
        while peek() == .percent {
            advance()
            expr = .percent(expr)
        }
        return expr
    }

    private mutating func parsePrimary() throws -> ASTNode {
        guard let token = peek() else {
            throw CalcError.incompleteExpression
        }

        switch token {
        case .number(let value):
            advance()
            return .number(value)

        case .identifier(let name):
            advance()
            return .variableRef(name)

        case .leftParen:
            advance()
            guard peek() != nil else {
                throw CalcError.incompleteExpression
            }
            let expr = try parseAdditive()
            guard peek() == .rightParen else {
                throw CalcError.incompleteExpression
            }
            advance()
            return expr

        default:
            throw CalcError.syntaxError("Unexpected token: \(token)")
        }
    }

    // MARK: - Helpers

    private func peek() -> Token? {
        position < tokens.count ? tokens[position] : nil
    }

    private func peekAt(_ offset: Int) -> Token? {
        let idx = position + offset
        return idx < tokens.count ? tokens[idx] : nil
    }

    @discardableResult
    private mutating func advance() -> Token? {
        guard position < tokens.count else { return nil }
        let token = tokens[position]
        position += 1
        return token
    }
}
