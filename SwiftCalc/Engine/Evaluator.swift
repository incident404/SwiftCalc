import Foundation

// MARK: - Evaluator

/// Evaluates an AST node using Decimal arithmetic and a variable context.
public struct Evaluator {

    /// Variable values available during evaluation.
    public let variables: [String: Decimal]

    public init(variables: [String: Decimal] = [:]) {
        self.variables = variables
    }

    /// Evaluate the AST and return a Decimal result.
    public func evaluate(_ node: ASTNode) throws -> Decimal {
        switch node {
        case .number(let value):
            return value

        case .variableRef(let name):
            guard let value = variables[name] else {
                throw CalcError.unknownVariable(name)
            }
            return value

        case .unaryMinus(let operand):
            return -(try evaluate(operand))

        case .percent(let operand):
            let val = try evaluate(operand)
            return decimalDivide(val, 100)

        case .binaryOp(let op, let left, let right):
            let lVal = try evaluate(left)
            if (op == .add || op == .subtract), case .percent(let pctExpr) = right {
                let pctVal = try evaluate(pctExpr)
                let delta = decimalDivide(lVal * pctVal, 100)
                return op == .add ? (lVal + delta) : (lVal - delta)
            }
            let rVal = try evaluate(right)
            return try applyBinaryOp(op, lVal, rVal)

        case .assignment(_, let expr):
            // The value of an assignment is the value of the expression
            return try evaluate(expr)
        }
    }

    // MARK: - Binary operations

    private func applyBinaryOp(_ op: BinaryOperator, _ left: Decimal, _ right: Decimal) throws -> Decimal {
        switch op {
        case .add:
            return left + right

        case .subtract:
            return left - right

        case .multiply:
            return left * right

        case .divide:
            if right == 0 {
                throw CalcError.divisionByZero
            }
            return decimalDivide(left, right)

        case .power:
            return try decimalPower(left, right)
        }
    }

    /// Perform precise Decimal division using NSDecimalNumber.
    private func decimalDivide(_ a: Decimal, _ b: Decimal) -> Decimal {
        let handler = NSDecimalNumberHandler(
            roundingMode: .plain,
            scale: 20,
            raiseOnExactness: false,
            raiseOnOverflow: false,
            raiseOnUnderflow: false,
            raiseOnDivideByZero: false
        )
        let result = (a as NSDecimalNumber).dividing(by: b as NSDecimalNumber, withBehavior: handler)
        return result as Decimal
    }

    /// Compute base^exponent using Decimal arithmetic.
    private func decimalPower(_ base: Decimal, _ exponent: Decimal) throws -> Decimal {
        // Check for integer exponent
        let expRounded = roundDecimal(exponent, scale: 0)
        if exponent == expRounded {
            let expInt = NSDecimalNumber(decimal: expRounded).intValue
            return decimalIntPower(base, expInt)
        }
        // Fractional exponent: fall back to Double
        let baseDouble = NSDecimalNumber(decimal: base).doubleValue
        let expDouble = NSDecimalNumber(decimal: exponent).doubleValue
        let result = pow(baseDouble, expDouble)
        guard result.isFinite else {
            throw CalcError.overflow
        }
        return Decimal(result)
    }

    /// Fast integer exponentiation using Decimal multiplication.
    private func decimalIntPower(_ base: Decimal, _ exponent: Int) -> Decimal {
        if exponent == 0 { return 1 }
        if exponent < 0 {
            let positive = decimalIntPower(base, -exponent)
            if positive == 0 { return 0 } // shouldn't happen but safety
            return decimalDivide(1, positive)
        }

        var result: Decimal = 1
        var b = base
        var exp = exponent
        // Exponentiation by squaring
        while exp > 0 {
            if exp % 2 == 1 {
                result *= b
            }
            b *= b
            exp /= 2
        }
        return result
    }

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
}
