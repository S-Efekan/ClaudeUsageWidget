#!/bin/zsh
# Builds ClaudeUsage.app (background updater) with the embedded widget, using Xcode.
# Output goes outside ~/Documents: iCloud sync adds file attributes that codesign refuses.
set -euo pipefail
cd "$(dirname "$0")"

OUT="$HOME/Library/Caches/ClaudeUsageWidget/xcode"
xcodebuild -project ClaudeUsage.xcodeproj -target ClaudeUsage -configuration Release \
  SYMROOT="$OUT/sym" OBJROOT="$OUT/obj" "$@" build | grep -E "error:|BUILD (SUCCEEDED|FAILED)"
echo "Built $OUT/sym/Release/ClaudeUsage.app"
