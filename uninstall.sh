#!/bin/zsh
# Stops the updater and removes what install.sh added (the widget goes with the app).
LABEL=local.efekan.claudeusage
launchctl bootout "gui/$UID/$LABEL" 2>/dev/null
pkill -f "ClaudeUsage.app/Contents/MacOS/ClaudeUsage"
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/ClaudeUsage.app" "$HOME/Library/Caches/ClaudeUsageWidget" "$HOME/Library/Application Support/ClaudeUsageWidget"
echo "Removed."
