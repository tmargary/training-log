#!/usr/bin/env bash
# Prints the xcodebuild arguments for one part of the iOS tests: ios-test-part.sh PART PARTS.
# UI tests are dealt out like cards, so a new one needs no entry anywhere. The first part also runs the quick tests.
set -euo pipefail
cd "$(dirname "$0")/../../ios/AppUITests"
if [ "$1" -eq 1 ]; then echo "-only-testing:TrainingLogTests"; fi
awk -v part="$1" -v parts="$2" '
  match($0, /class [A-Za-z0-9_]+: *XCTestCase/) { split(substr($0, RSTART), words, /[ :]+/); suite = words[2] }
  match($0, /^ +func test[A-Za-z0-9_]*\(/) { name = substr($0, RSTART, RLENGTH - 1); sub(/^ +func /, "", name)
    if (count++ % parts == part - 1) print "-only-testing:TrainingLogUITests/" suite "/" name }
' $(ls ./*.swift | LC_ALL=C sort)
