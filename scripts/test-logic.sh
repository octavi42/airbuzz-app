#!/bin/bash
# Build and run the Swift logic tests on this Mac (no simulator, no band).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
mkdir -p build/logic
swiftc -swift-version 6 -warnings-as-errors -module-cache-path build/ModuleCache \
    App/Sources/SetupGuide.swift App/Sources/BuzzMyAirIntent.swift \
    App/Sources/AirFailure.swift App/Sources/ActivityReport.swift \
    App/Tests/AirLinkStub.swift App/Tests/main.swift -o build/logic/logic_test
build/logic/logic_test
