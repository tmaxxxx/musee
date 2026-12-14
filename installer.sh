#!/bin/zsh
# Installe Tableau en une ligne :
#   curl -fsSL https://raw.githubusercontent.com/tmaxxxx/tableau/main/installer.sh | zsh
set -e
if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 26 ]]; then echo "❌ Tableau demande macOS 26 (Tahoe) ou plus récent."; exit 1; fi
echo "⬇️  Téléchargement de Tableau…"
TMP=$(mktemp -d)
curl -fsSL https://github.com/tmaxxxx/tableau/releases/latest/download/Tableau.zip -o "$TMP/Tableau.zip"
pkill -x Tableau 2>/dev/null || true
rm -rf /Applications/Tableau.app
ditto -x -k "$TMP/Tableau.zip" /Applications
rm -rf "$TMP"
# s'ouvre tout seul à chaque démarrage du Mac
osascript -e 'tell application "System Events" to if not (exists login item "Tableau") then make login item at end with properties {path:"/Applications/Tableau.app", hidden:false}' >/dev/null 2>&1 || true
open /Applications/Tableau.app
echo "✅ Tableau est installé ! Il est en haut à gauche de ton bureau et s'ouvrira à chaque démarrage."
