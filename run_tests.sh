#!/bin/bash
set -e

# Run SwiftCalc unit tests
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build_tests"

echo "=== Running SwiftCalc Tests ==="
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SOURCES=(
    "$PROJECT_DIR/SwiftCalc/Engine/CalcError.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/Token.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/ASTNode.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/Parser.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/Evaluator.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/VariableManager.swift"
    "$PROJECT_DIR/SwiftCalc/Engine/ResultFormatter.swift"
    "$PROJECT_DIR/SwiftCalc/Persistence/PersistenceManager.swift"
    "$PROJECT_DIR/SwiftCalc/Updates/UpdateManager.swift"
    "$PROJECT_DIR/SwiftCalc/UI/CalculatorViewModel.swift"
    "$PROJECT_DIR/SwiftCalcTests/TestSupport.swift"
    "$PROJECT_DIR/SwiftCalcTests/EngineTests.swift"
)

cat > "$BUILD_DIR/main.swift" << 'RUNNER'
import Foundation

print("Starting SwiftCalc Test Suite...\n")
var passed = 0
var failed = 0
let startTime = Date()

for (name, testFunc) in EngineTests.suite {
    currentTestName = name
    let testInstance = EngineTests()
    testInstance.setUp()
    let prevFailCount = testFailures.count
    do {
        try testFunc(testInstance)
        if testFailures.count == prevFailCount {
            print("  ✅ PASS: \(name)")
            passed += 1
        } else {
            failed += 1
        }
    } catch {
        print("  ❌ FAIL: \(name) - Threw unexpected error: \(error)")
        failed += 1
    }
    testInstance.tearDown()
}

let elapsed = Date().timeIntervalSince(startTime)
print("\n=== Test Summary ===")
print("Total:    \(passed + failed)")
print("Passed:   \(passed)")
print("Failed:   \(failed)")
print("Duration: \(String(format: "%.3f", elapsed))s\n")

if failed > 0 {
    print("❌ SOME TESTS FAILED")
    exit(1)
} else {
    print("🎉 ALL TESTS PASSED SUCCESSFULLY!")
    exit(0)
}
RUNNER

echo "Compiling test binary..."
swiftc \
    -target arm64-apple-macosx14.0 \
    -sdk $(xcrun --show-sdk-path) \
    -module-name SwiftCalcTests \
    -o "$BUILD_DIR/SwiftCalcTestsRunner" \
    "${SOURCES[@]}" \
    "$BUILD_DIR/main.swift"

echo "Executing tests..."
echo ""
"$BUILD_DIR/SwiftCalcTestsRunner"
