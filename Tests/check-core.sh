#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
swiftc -frontend -parse ViePNPiano/*.swift
swiftc ViePNPiano/Lessons.swift ViePNPiano/StudioMIDI.swift Tests/main.swift -o "$work/test"
"$work/test"
