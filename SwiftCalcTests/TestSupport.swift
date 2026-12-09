#if canImport(XCTest)
import XCTest
#else
import Foundation

open class XCTestCase {
    public required init() {}
    open func setUp() {}
    open func tearDown() {}

    public static var allTests: [(String, (XCTestCase) throws -> Void)] = []
}

public var testFailures: [(test: String, message: String, file: String, line: Int)] = []
public var currentTestName: String = ""

public func XCTAssertEqual<T: Equatable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        let valA = try a()
        let valB = try b()
        if valA != valB {
            let msg = message.isEmpty ? "(\"\(valA)\") is not equal to (\"\(valB)\")" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertTrue(_ condition: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        if try !condition() {
            let msg = message.isEmpty ? "Condition is false" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertFalse(_ condition: @autoclosure () throws -> Bool, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        if try condition() {
            let msg = message.isEmpty ? "Condition is true" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertNotNil(_ value: @autoclosure () throws -> Any?, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        if try value() == nil {
            let msg = message.isEmpty ? "Value is nil" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertNil(_ value: @autoclosure () throws -> Any?, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        if try value() != nil {
            let msg = message.isEmpty ? "Value is not nil" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertGreaterThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        let valA = try a()
        let valB = try b()
        if valA < valB {
            let msg = message.isEmpty ? "(\"\(valA)\") is less than (\"\(valB)\")" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTAssertLessThanOrEqual<T: Comparable>(_ a: @autoclosure () throws -> T, _ b: @autoclosure () throws -> T, _ message: String = "", file: StaticString = #file, line: UInt = #line) {
    do {
        let valA = try a()
        let valB = try b()
        if valA > valB {
            let msg = message.isEmpty ? "(\"\(valA)\") is greater than (\"\(valB)\")" : message
            testFailures.append((currentTestName, msg, "\(file)", Int(line)))
            print("  ❌ FAIL [\(file):\(line)] \(msg)")
        }
    } catch {
        testFailures.append((currentTestName, "Unexpected error: \(error)", "\(file)", Int(line)))
        print("  ❌ FAIL [\(file):\(line)] Unexpected error: \(error)")
    }
}

public func XCTFail(_ message: String = "", file: StaticString = #file, line: UInt = #line) {
    let msg = message.isEmpty ? "Test failed" : message
    testFailures.append((currentTestName, msg, "\(file)", Int(line)))
    print("  ❌ FAIL [\(file):\(line)] \(msg)")
}
#endif
