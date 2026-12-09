#!/usr/bin/env zsh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> 1. Generate Xcode project"
xcodegen generate

echo "==> 2. Build & run XCTest"
xcodebuild \
  -project DigitalFly.xcodeproj \
  -scheme DigitalFly \
  -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath .build \
  test

echo "==> 3. Run binary self-check"
.build/Build/Products/Debug/DigitalFly.app/Contents/MacOS/DigitalFly --self-check

echo "==> 4. Run ETL Python unit tests"
python3 -m unittest discover -s ETL -p "test_*.py" -v

echo "ALL CHECKS PASSED"
