#!/bin/zsh
# Construit Tableau.app et la copie dans /Applications.
set -e
cd "$(dirname "$0")"
# vérifications : macOS 26 (Tahoe) minimum pour le verre Liquid Glass, et le compilateur Swift
if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 26 ]]; then echo "Tableau demande macOS 26 (Tahoe) ou plus récent."; exit 1; fi
if ! command -v swiftc >/dev/null; then echo "Il faut les outils de développement d'Apple : lance  xcode-select --install  puis relance ce script."; exit 1; fi
APP="Tableau.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/images"
# pour tous les Mac (puces Apple et Intel)
for a in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $a-apple-macos26.0 main.swift -o "Tableau-$a" -framework Cocoa -framework SwiftUI -framework ServiceManagement
done
lipo -create Tableau-arm64 Tableau-x86_64 -output "$APP/Contents/MacOS/Tableau" && rm Tableau-arm64 Tableau-x86_64
cp tableaux.json "$APP/Contents/Resources/"
cp images/*.jpg "$APP/Contents/Resources/images/"
# icône : La Nuit étoilée dans un cadre de verre
"$APP/Contents/MacOS/Tableau" --icone icone.png images/001.jpg
rm -rf Tableau.iconset && mkdir Tableau.iconset
for t in 16 32 128 256 512; do
  sips -z $t $t icone.png --out Tableau.iconset/icon_${t}x${t}.png >/dev/null
  sips -z $((t*2)) $((t*2)) icone.png --out Tableau.iconset/icon_${t}x${t}@2x.png >/dev/null
done
iconutil -c icns Tableau.iconset -o "$APP/Contents/Resources/Tableau.icns" && rm -rf Tableau.iconset
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Tableau</string>
  <key>CFBundleIdentifier</key><string>perso.tableau</string>
  <key>CFBundleExecutable</key><string>Tableau</string>
  <key>CFBundleIconFile</key><string>Tableau</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep -s - "$APP"
echo "OK : $APP prêt"
# --zip : prépare Tableau.zip pour la page Releases de GitHub (sans l'installer)
if [[ "$1" == "--zip" ]]; then rm -f Tableau.zip; ditto -c -k --keepParent "$APP" Tableau.zip; echo "Tableau.zip prêt"; exit 0; fi
pkill -x Tableau || true
rm -rf /Applications/Tableau.app && cp -R "$APP" /Applications/ && echo "Copié dans Applications"
