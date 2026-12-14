#!/bin/zsh
# Installe Musée en une ligne :
#   curl -fsSL https://raw.githubusercontent.com/tmaxxxx/musee/main/installer.sh | zsh
set -e
if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 26 ]]; then echo "❌ Musée demande macOS 26 (Tahoe) ou plus récent."; exit 1; fi
echo "⬇️  Téléchargement de Musée…"
TMP=$(mktemp -d)
curl -fsSL https://github.com/tmaxxxx/musee/releases/latest/download/Musee.zip -o "$TMP/Musee.zip"
pkill -x Tableau 2>/dev/null || true; pkill -x Musee 2>/dev/null || true
rm -rf /Applications/Tableau.app /Applications/Musée.app
# ancien nom « Tableau » : on retire son ouverture au démarrage
osascript -e 'tell application "System Events" to if (exists login item "Tableau") then delete login item "Tableau"' >/dev/null 2>&1 || true
ditto -x -k "$TMP/Musee.zip" /Applications
rm -rf "$TMP"
# s'ouvre tout seul à chaque démarrage du Mac
osascript -e 'tell application "System Events" to if not (exists login item "Musée") then make login item at end with properties {path:"/Applications/Musée.app", hidden:false}' >/dev/null 2>&1 || true
open /Applications/Musée.app
echo "✅ Musée est installé ! Il est en haut à gauche de ton bureau et s'ouvrira à chaque démarrage."
