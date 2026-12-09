#!/bin/bash
set -e

# SwiftCalc Build Script
# Builds the app bundle for Apple Silicon (arm64) without requiring Xcode IDE

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/SwiftCalc.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "=== SwiftCalc Build ==="
echo "Project: $PROJECT_DIR"
echo "Output: $APP_BUNDLE"

# Clean previous build
rm -rf "$BUILD_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

# Collect all Swift source files
SOURCES=(
    "$PROJECT_DIR/SwiftCalc/main.swift"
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
    "$PROJECT_DIR/SwiftCalc/UI/CalcTheme.swift"
    "$PROJECT_DIR/SwiftCalc/UI/WindowLayoutManager.swift"
    "$PROJECT_DIR/SwiftCalc/UI/ExpressionTextField.swift"
    "$PROJECT_DIR/SwiftCalc/UI/CalculatorRowView.swift"
    "$PROJECT_DIR/SwiftCalc/UI/ContentView.swift"
    "$PROJECT_DIR/SwiftCalc/UI/CalculatorWindowController.swift"
    "$PROJECT_DIR/SwiftCalc/UI/AboutWindowController.swift"
    "$PROJECT_DIR/SwiftCalc/UI/AppDelegate.swift"
)

echo "Compiling ${#SOURCES[@]} source files..."

# Compile for arm64 only, targeting macOS 14
swiftc \
    -target arm64-apple-macosx14.0 \
    -sdk $(xcrun --show-sdk-path) \
    -O \
    -module-name SwiftCalc \
    -o "$MACOS_DIR/SwiftCalc" \
    "${SOURCES[@]}"

echo "Compilation successful."

# Copy Info.plist and AppIcon
cp "$PROJECT_DIR/SwiftCalc/Info.plist" "$CONTENTS_DIR/Info.plist"
[ -f "$PROJECT_DIR/SwiftCalc/AppIcon.icns" ] && cp "$PROJECT_DIR/SwiftCalc/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"

# Create PkgInfo
echo -n "APPL????" > "$CONTENTS_DIR/PkgInfo"

# Ad-hoc sign for Apple Silicon
echo "Signing app bundle (ad-hoc)..."
xattr -rc "$APP_BUNDLE" 2>/dev/null || true
xattr -d com.apple.FinderInfo "$APP_BUNDLE" 2>/dev/null || true
codesign -s - --force --deep "$APP_BUNDLE"

echo ""
echo "=== Build Complete ==="
echo "App bundle: $APP_BUNDLE"
echo ""
echo "To run: open $APP_BUNDLE"
echo "To create DMG: ./create_dmg.sh"
