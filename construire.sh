#!/bin/zsh
# Construit Musée.app et la copie dans /Applications.
set -e
cd "$(dirname "$0")"
# vérifications : macOS 26 (Tahoe) minimum pour le verre Liquid Glass, et le compilateur Swift
if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 26 ]]; then echo "Musée demande macOS 26 (Tahoe) ou plus récent."; exit 1; fi
if ! command -v swiftc >/dev/null; then echo "Il faut les outils de développement d'Apple : lance  xcode-select --install  puis relance ce script."; exit 1; fi
APP="Musée.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/images"
# pour tous les Mac (puces Apple et Intel)
for a in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $a-apple-macos26.0 main.swift -o "Musee-$a" -framework Cocoa -framework SwiftUI -framework ServiceManagement
done
lipo -create Musee-arm64 Musee-x86_64 -output "$APP/Contents/MacOS/Musee" && rm Musee-arm64 Musee-x86_64
cp tableaux.json "$APP/Contents/Resources/"
cp images/*.jpg "$APP/Contents/Resources/images/"
# icône : La Nuit étoilée dans un cadre de verre
"$APP/Contents/MacOS/Musee" --icone icone.png images/001.jpg
rm -rf Musee.iconset && mkdir Musee.iconset
for t in 16 32 128 256 512; do
  sips -z $t $t icone.png --out Musee.iconset/icon_${t}x${t}.png >/dev/null
  sips -z $((t*2)) $((t*2)) icone.png --out Musee.iconset/icon_${t}x${t}@2x.png >/dev/null
done
iconutil -c icns Musee.iconset -o "$APP/Contents/Resources/Musee.icns" && rm -rf Musee.iconset
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Musée</string>
  <key>CFBundleDisplayName</key><string>Musée</string>
  <key>CFBundleIdentifier</key><string>perso.musee</string>
  <key>CFBundleExecutable</key><string>Musee</string>
  <key>CFBundleIconFile</key><string>Musee</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep -s - "$APP"
echo "OK : $APP prêt"
# --zip : prépare Musee.zip pour la page Releases de GitHub (sans l'installer)
if [[ "$1" == "--zip" ]]; then rm -f Musee.zip; ditto -c -k --keepParent "$APP" Musee.zip; echo "Musee.zip prêt"; exit 0; fi
pkill -x Tableau || true; pkill -x Musee || true
rm -rf /Applications/Tableau.app /Applications/Musée.app && cp -R "$APP" /Applications/ && echo "Copié dans Applications"
