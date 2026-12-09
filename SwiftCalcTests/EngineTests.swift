import Foundation
#if canImport(XCTest)
import XCTest
#endif
#if canImport(SwiftCalc)
@testable import SwiftCalc
#endif

final class EngineTests: XCTestCase {

    // MARK: - Helper

    private func evaluate(_ expression: String, variables: [String: Decimal] = [:]) throws -> Decimal {
        var lexer = Lexer(expression)
        let tokens = try lexer.tokenize()
        var parser = Parser(tokens: tokens)
        let ast = try parser.parse()
        let evaluator = Evaluator(variables: variables)
        return try evaluator.evaluate(ast)
    }

    private func recalc(_ expressions: [String]) -> [Result<Decimal, CalcError>] {
        let vm = VariableManager()
        let rows = expressions.map { RowInput(id: UUID(), expression: $0) }
        let results = vm.recalculateAll(rows: rows)
        return results.map { $0.result }
    }

    // MARK: - Basic Arithmetic

    func testAddition() throws {
        XCTAssertEqual(try evaluate("123+123"), 246)
    }

    func testSubtraction() throws {
        XCTAssertEqual(try evaluate("100-25"), 75)
    }

    func testMultiplication() throws {
        XCTAssertEqual(try evaluate("12*5"), 60)
    }

    func testDivision() throws {
        XCTAssertEqual(try evaluate("100/4"), 25)
    }

    func testParentheses() throws {
        XCTAssertEqual(try evaluate("(10+5)*2"), 30)
    }

    func testNegativeValues() throws {
        XCTAssertEqual(try evaluate("-25+10"), -15)
    }

    func testPower() throws {
        XCTAssertEqual(try evaluate("2^8"), 256)
        XCTAssertEqual(try evaluate("3^3"), 27)
    }

    func testDecimalValues() throws {
        XCTAssertEqual(try evaluate("12.5*2"), 25)
    }

    // MARK: - Decimal Precision

    func testDecimalPrecision() throws {
        // This is the critical test: 0.1 + 0.2 must equal exactly 0.3
        let result = try evaluate("0.1+0.2")
        XCTAssertEqual(result, Decimal(string: "0.3"))
    }

    func testDecimalPrecision2() throws {
        let result = try evaluate("1.1+2.2")
        XCTAssertEqual(result, Decimal(string: "3.3"))
    }

    // MARK: - Operator Precedence

    func testPrecedence1() throws {
        // 2 + 3 * 4 = 14 (not 20)
        XCTAssertEqual(try evaluate("2+3*4"), 14)
    }

    func testPrecedence2() throws {
        XCTAssertEqual(try evaluate("10-2*3"), 4)
    }

    func testPrecedence3() throws {
        // Power has higher precedence than multiply
        XCTAssertEqual(try evaluate("2*3^2"), 18) // 2 * 9 = 18
    }

    // MARK: - Right Associativity of Power

    func testPowerRightAssociative() throws {
        // 2^3^2 = 2^(3^2) = 2^9 = 512, not (2^3)^2 = 64
        XCTAssertEqual(try evaluate("2^3^2"), 512)
    }

    // MARK: - Nested Parentheses

    func testNestedParentheses() throws {
        XCTAssertEqual(try evaluate("((2+3)*(4+1))"), 25)
    }

    // MARK: - Comma as Decimal Separator

    func testCommaDecimalSeparator() throws {
        XCTAssertEqual(try evaluate("12,5*2"), 25)
    }

    // MARK: - Unary Minus

    func testUnaryMinus() throws {
        XCTAssertEqual(try evaluate("-5"), -5)
        XCTAssertEqual(try evaluate("-(3+2)"), -5)
        XCTAssertEqual(try evaluate("3*-2"), -6)
    }

    // MARK: - Percentages

    func testPercentageStandalone() throws {
        XCTAssertEqual(try evaluate("50%"), Decimal(string: "0.5"))
        XCTAssertEqual(try evaluate("12.5%"), Decimal(string: "0.125"))
        XCTAssertEqual(try evaluate("-25%"), Decimal(string: "-0.25"))
        XCTAssertEqual(try evaluate("(10+20)%"), Decimal(string: "0.3"))
    }

    func testPercentageMultiplyAndDivide() throws {
        XCTAssertEqual(try evaluate("200*10%"), 20)
        XCTAssertEqual(try evaluate("10%*200"), 20)
        XCTAssertEqual(try evaluate("100/50%"), 200)
        XCTAssertEqual(try evaluate("2^50%"), Decimal(pow(2.0, 0.5)))
    }

    func testPercentageAddAndSubtract() throws {
        XCTAssertEqual(try evaluate("100+20%"), 120)
        XCTAssertEqual(try evaluate("100-20%"), 80)
        XCTAssertEqual(try evaluate("250+15%"), Decimal(string: "287.5"))
        XCTAssertEqual(try evaluate("250-15%"), Decimal(string: "212.5"))
        XCTAssertEqual(try evaluate("100+10%+10%"), 121)
        XCTAssertEqual(try evaluate("100+(10+10)%"), 120)
    }

    func testPercentageWithVariables() {
        let results = recalc(["price=250", "tax=10", "price+tax%", "discount=15%", "price*discount"])
        XCTAssertEqual(try results[0].get(), 250)
        XCTAssertEqual(try results[1].get(), 10)
        XCTAssertEqual(try results[2].get(), 275)
        XCTAssertEqual(try results[3].get(), Decimal(string: "0.15"))
        XCTAssertEqual(try results[4].get(), Decimal(string: "37.5"))
    }

    func testPercentageSyntaxErrors() {
        let results = recalc(["%50", "100+%"])
        for (i, res) in results.enumerated() {
            if case .failure(_) = res {
                // Expected
            } else {
                XCTFail("Expected syntax error for invalid percentage at index \(i)")
            }
        }
    }

    // MARK: - Variables via VariableManager

    func testSimpleVariable() {
        let results = recalc(["x=28.5", "x*234"])
        XCTAssertEqual(try results[0].get(), Decimal(string: "28.5"))
        XCTAssertEqual(try results[1].get(), Decimal(string: "6669"))
    }

    func testVariableIndependentOfOrder() {
        // Variable used BEFORE its declaration
        let results = recalc(["price*2", "price=250"])
        XCTAssertEqual(try results[0].get(), 500)
        XCTAssertEqual(try results[1].get(), 250)
    }

    func testMultiLevelDependencies() {
        let results = recalc(["a=10", "b=a*2", "c=b+5"])
        XCTAssertEqual(try results[0].get(), 10)
        XCTAssertEqual(try results[1].get(), 20)
        XCTAssertEqual(try results[2].get(), 25)
    }

    func testEmptyExpression() {
        let results = recalc([""])
        XCTAssertEqual(try results[0].get(), 0)
    }

    // MARK: - Error Cases

    func testDivisionByZero() {
        let results = recalc(["1/0"])
        if case .failure(let error) = results[0] {
            XCTAssertEqual(error, CalcError.divisionByZero)
        } else {
            XCTFail("Expected division by zero error")
        }
    }

    func testUnknownVariable() {
        let results = recalc(["xyz*2"])
        if case .failure(let error) = results[0] {
            XCTAssertEqual(error, CalcError.unknownVariable("xyz"))
        } else {
            XCTFail("Expected unknown variable error")
        }
    }

    func testDuplicateVariable() {
        let results = recalc(["x=10", "x=20"])
        // Both rows should have duplicate error
        if case .failure(let error) = results[0] {
            XCTAssertEqual(error, CalcError.duplicateVariable("x"))
        } else {
            XCTFail("Expected duplicate variable error for row 0")
        }
        if case .failure(let error) = results[1] {
            XCTAssertEqual(error, CalcError.duplicateVariable("x"))
        } else {
            XCTFail("Expected duplicate variable error for row 1")
        }
    }

    func testCircularDependency() {
        let results = recalc(["a=b", "b=a"])
        // Both should report circular dependency
        for (i, result) in results.enumerated() {
            if case .failure(let error) = result {
                XCTAssertEqual(error, CalcError.circularDependency, "Row \(i) should have circular dependency")
            } else {
                XCTFail("Expected circular dependency error for row \(i)")
            }
        }
    }

    func testSyntaxError() {
        let results = recalc(["2++3"])
        if case .failure(_) = results[0] {
            // Expected
        } else {
            XCTFail("Expected syntax error")
        }
    }

    func testMissingCloseParen() {
        let results = recalc(["(2+3"])
        if case .failure(let err) = results[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for unclosed paren")
        }
    }

    func testIncompleteExpressions() {
        // Trailing operator
        let r1 = recalc(["123+"])
        if case .failure(let err) = r1[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for 123+")
        }

        // Lonely dot
        let r2 = recalc(["."])
        if case .failure(let err) = r2[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for .")
        }

        // Incomplete variable assignment
        let r3 = recalc(["x="])
        if case .failure(let err) = r3[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for x=")
        }

        // Dependent on incomplete variable
        let r4 = recalc(["x=", "x*2"])
        if case .failure(let err) = r4[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for row 0")
        }
        if case .failure(let err) = r4[1] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for row 1 depending on incomplete x")
        }

        // Single variable character typed during declaration
        let r5 = recalc(["x"])
        if case .failure(let err) = r5[0] {
            XCTAssertEqual(err, CalcError.incompleteExpression)
        } else {
            XCTFail("Expected incomplete expression for standalone undefined variable 'x'")
        }
    }

    func testNonLatinCharacter() {
        let results = recalc(["х+5"])
        if case .failure(let error) = results[0] {
            XCTAssertEqual(error, CalcError.nonLatinCharacter("х"))
            XCTAssertEqual(error.description, "Latin letters only")
        } else {
            XCTFail("Expected nonLatinCharacter error")
        }
    }

    // MARK: - ResultFormatter Tests

    func testFormatterDecimalPlaces() {
        let value = Decimal(string: "12.123456789")!

        let f0 = ResultFormatter(maxDecimalPlaces: 0)
        XCTAssertEqual(f0.displayString(from: value), "12")

        let f2 = ResultFormatter(maxDecimalPlaces: 2)
        XCTAssertEqual(f2.displayString(from: value), "12.12")

        let f4 = ResultFormatter(maxDecimalPlaces: 4)
        XCTAssertEqual(f4.displayString(from: value), "12.1235")

        let f6 = ResultFormatter(maxDecimalPlaces: 6)
        XCTAssertEqual(f6.displayString(from: value), "12.123457")

        let f10 = ResultFormatter(maxDecimalPlaces: 10)
        XCTAssertEqual(f10.displayString(from: value), "12.123456789")

        let f15 = ResultFormatter(maxDecimalPlaces: 15)
        XCTAssertEqual(f15.displayString(from: value), "12.123456789")
    }

    func testFormatterTrailingZeros() {
        let f = ResultFormatter(maxDecimalPlaces: 15)
        XCTAssertEqual(f.displayString(from: Decimal(string: "25.5")!), "25.5")
        XCTAssertEqual(f.displayString(from: Decimal(string: "100")!), "100")
    }

    func testFormatterThousandsGrouping() {
        let f = ResultFormatter(maxDecimalPlaces: 6, groupDigitsWithSpaces: true)
        XCTAssertEqual(f.displayString(from: 1000), "1 000")
        XCTAssertEqual(f.displayString(from: 1000000), "1 000 000")
        XCTAssertEqual(f.displayString(from: Decimal(string: "1234567.89")!), "1 234 567.89")
        XCTAssertEqual(f.displayString(from: -1234567), "-1 234 567")
    }

    func testFormatterCopyString() {
        let f = ResultFormatter(maxDecimalPlaces: 6, groupDigitsWithSpaces: true)
        let value = Decimal(string: "1234567.89")!
        // Copy should NOT have grouping
        XCTAssertEqual(f.copyString(from: value), "1234567.89")
    }

    func testFormatterCopyPreservesSign() {
        let f = ResultFormatter(maxDecimalPlaces: 6)
        XCTAssertEqual(f.copyString(from: Decimal(-42)), "-42")
    }

    // MARK: - ViewModel Row Management

    private func createTestViewModel() -> CalculatorViewModel {
        let suiteName = "SwiftCalcTest.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        let pm = PersistenceManager(defaults: defaults)
        return CalculatorViewModel(persistence: pm)
    }

    func testInitialState() {
        let vm = createTestViewModel()
        XCTAssertEqual(vm.rows.count, 1)
        XCTAssertEqual(vm.activeRowIndex(), 0)
    }

    func testInsertRow() {
        let vm = createTestViewModel()
        let firstId = vm.rows[0].id
        let newId = vm.insertRow(after: firstId)
        XCTAssertNotNil(newId)
        XCTAssertEqual(vm.rows.count, 2)
        XCTAssertEqual(vm.activeRowId, newId)
    }

    func testMaxRows() {
        let vm = createTestViewModel()
        // Fill to 10 rows
        while vm.rows.count < 10 {
            vm.appendRow()
        }
        XCTAssertEqual(vm.rows.count, 10)
        // Try to add 11th
        let result = vm.appendRow()
        XCTAssertNil(result)
        XCTAssertEqual(vm.rows.count, 10)
    }

    func testRemoveEmptyRow() {
        let vm = createTestViewModel()
        vm.appendRow()
        XCTAssertEqual(vm.rows.count, 2)
        let secondId = vm.rows[1].id
        // Second row is empty, should be removable
        XCTAssertTrue(vm.isRowEmpty(secondId))
        XCTAssertTrue(vm.removeRow(secondId))
        XCTAssertEqual(vm.rows.count, 1)
    }

    func testCannotRemoveOnlyRow() {
        let vm = createTestViewModel()
        XCTAssertEqual(vm.rows.count, 1)
        let onlyId = vm.rows[0].id
        XCTAssertFalse(vm.removeRow(onlyId))
        XCTAssertEqual(vm.rows.count, 1)
    }

    // MARK: - UpdateManager Version Comparison

    func testVersionComparison() {
        XCTAssertTrue(UpdateManager.isNewerVersion("1.2", than: "1.1"))
        XCTAssertTrue(UpdateManager.isNewerVersion("v1.2.0", than: "1.1"))
        XCTAssertTrue(UpdateManager.isNewerVersion("1.1.1", than: "1.1"))
        XCTAssertTrue(UpdateManager.isNewerVersion("1.10", than: "1.2"))
        XCTAssertTrue(UpdateManager.isNewerVersion("2.0", than: "1.9.9"))
        XCTAssertFalse(UpdateManager.isNewerVersion("1.1", than: "1.1"))
        XCTAssertFalse(UpdateManager.isNewerVersion("v1.1.0", than: "1.1"))
        XCTAssertFalse(UpdateManager.isNewerVersion("1.0", than: "1.1"))
    }

    public static let suite: [(String, (EngineTests) throws -> Void)] = [
        ("testAddition", { try $0.testAddition() }),
        ("testSubtraction", { try $0.testSubtraction() }),
        ("testMultiplication", { try $0.testMultiplication() }),
        ("testDivision", { try $0.testDivision() }),
        ("testParentheses", { try $0.testParentheses() }),
        ("testNegativeValues", { try $0.testNegativeValues() }),
        ("testPower", { try $0.testPower() }),
        ("testDecimalValues", { try $0.testDecimalValues() }),
        ("testDecimalPrecision", { try $0.testDecimalPrecision() }),
        ("testDecimalPrecision2", { try $0.testDecimalPrecision2() }),
        ("testPrecedence1", { try $0.testPrecedence1() }),
        ("testPrecedence2", { try $0.testPrecedence2() }),
        ("testPrecedence3", { try $0.testPrecedence3() }),
        ("testPowerRightAssociative", { try $0.testPowerRightAssociative() }),
        ("testNestedParentheses", { try $0.testNestedParentheses() }),
        ("testCommaDecimalSeparator", { try $0.testCommaDecimalSeparator() }),
        ("testUnaryMinus", { try $0.testUnaryMinus() }),
        ("testPercentageStandalone", { try $0.testPercentageStandalone() }),
        ("testPercentageMultiplyAndDivide", { try $0.testPercentageMultiplyAndDivide() }),
        ("testPercentageAddAndSubtract", { try $0.testPercentageAddAndSubtract() }),
        ("testPercentageWithVariables", { $0.testPercentageWithVariables() }),
        ("testPercentageSyntaxErrors", { $0.testPercentageSyntaxErrors() }),
        ("testSimpleVariable", { $0.testSimpleVariable() }),
        ("testVariableIndependentOfOrder", { $0.testVariableIndependentOfOrder() }),
        ("testMultiLevelDependencies", { $0.testMultiLevelDependencies() }),
        ("testEmptyExpression", { $0.testEmptyExpression() }),
        ("testDivisionByZero", { $0.testDivisionByZero() }),
        ("testUnknownVariable", { $0.testUnknownVariable() }),
        ("testDuplicateVariable", { $0.testDuplicateVariable() }),
        ("testCircularDependency", { $0.testCircularDependency() }),
        ("testSyntaxError", { $0.testSyntaxError() }),
        ("testMissingCloseParen", { $0.testMissingCloseParen() }),
        ("testIncompleteExpressions", { $0.testIncompleteExpressions() }),
        ("testNonLatinCharacter", { $0.testNonLatinCharacter() }),
        ("testFormatterDecimalPlaces", { $0.testFormatterDecimalPlaces() }),
        ("testFormatterTrailingZeros", { $0.testFormatterTrailingZeros() }),
        ("testFormatterThousandsGrouping", { $0.testFormatterThousandsGrouping() }),
        ("testFormatterCopyString", { $0.testFormatterCopyString() }),
        ("testFormatterCopyPreservesSign", { $0.testFormatterCopyPreservesSign() }),
        ("testInitialState", { $0.testInitialState() }),
        ("testInsertRow", { $0.testInsertRow() }),
        ("testMaxRows", { $0.testMaxRows() }),
        ("testRemoveEmptyRow", { $0.testRemoveEmptyRow() }),
        ("testCannotRemoveOnlyRow", { $0.testCannotRemoveOnlyRow() }),
        ("testVersionComparison", { $0.testVersionComparison() })
    ]
}
