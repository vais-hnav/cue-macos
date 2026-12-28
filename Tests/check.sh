#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swiftc -module-cache-path .build/modules Sources/Library.swift Tests/LibraryTests.swift -o .build/LibraryTests
.build/LibraryTests
