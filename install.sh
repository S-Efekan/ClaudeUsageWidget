#!/bin/zsh
# Builds the app and widget, copies them to ~/Applications and starts the updater at every login.
set -euo pipefail
cd "$(dirname "$0")"

LABEL=local.efekan.claudeusage
SRC="$HOME/Library/Caches/ClaudeUsageWidget/xcode/sym/Release/ClaudeUsage.app"
DEST="$HOME/Applications/ClaudeUsage.app"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"

./build.sh
pkill -f "ClaudeUsage.app/Contents/MacOS/ClaudeUsage" || true
launchctl bootout "gui/$UID/$LABEL" 2>/dev/null || true

mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
rm -rf "$DEST"
ditto "$SRC" "$DEST"

# Xcode registers the build output too; drop it so macOS only knows the installed widget.
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
WIDGET="Contents/PlugIns/ClaudeUsageWidget.appex"
pluginkit -r "$SRC/$WIDGET" || true
"$LSREGISTER" -u "$SRC" || true
"$LSREGISTER" -f "$DEST"
pluginkit -a "$DEST/$WIDGET"
pkill -x ClaudeUsageWidget || true   # macOS restarts it from the installed copy

cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DEST/Contents/MacOS/ClaudeUsage</string></array>
  <key>RunAtLoad</key><true/>
  <key>LimitLoadToSessionType</key><string>Aqua</string>
</dict></plist>
PLIST

launchctl bootstrap "gui/$UID" "$AGENT"
echo "Installed $DEST and started it; it will open at every login."
