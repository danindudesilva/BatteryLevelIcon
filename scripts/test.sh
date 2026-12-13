#!/bin/bash
# Runs the unit tests with either Xcode or only the Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."

flags=()
developer_dir="$(xcode-select -p)"
if [[ "$developer_dir" == */CommandLineTools ]]; then
    # The Command Line Tools do not add Swift Testing to the search paths.
    frameworks="$developer_dir/Library/Developer/Frameworks"
    flags=(--disable-xctest -Xswiftc -F -Xswiftc "$frameworks" -Xlinker -F -Xlinker "$frameworks" -Xlinker -rpath -Xlinker "$frameworks")
fi

swift test ${flags[@]+"${flags[@]}"}
