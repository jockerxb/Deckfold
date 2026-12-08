#!/bin/bash
# 编译并组装 dist/Deckfold.app
#   ./make-app.sh              当前芯片
#   ./make-app.sh --universal  Apple 芯片 + Intel，并打包 dist/Deckfold.zip
set -euo pipefail
cd "$(dirname "$0")"
VERSION=0.2
BUILD=$(git rev-list --count HEAD 2>/dev/null || echo 1)
APP=dist/Deckfold.app
BIN=$(mktemp -d)/Deckfold
build() { # 参数：芯片  输出
  swift build -c release --product Deckfold --triple "$1-apple-macosx14.0" --scratch-path ".build/$1"
  cp "$(swift build -c release --product Deckfold --triple "$1-apple-macosx14.0" --scratch-path ".build/$1" --show-bin-path)/Deckfold" "$2"
}
if [ "${1:-}" = "--universal" ]; then
  build arm64 "$BIN.arm64"; build x86_64 "$BIN.x86_64"
  lipo -create "$BIN.arm64" "$BIN.x86_64" -output "$BIN"
else
  build "$(uname -m)" "$BIN"
fi
strip -S -x "$BIN" # 去掉调试信息，里面带有编译者的本机路径
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Deckfold"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cp -R Resources/*.lproj "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Deckfold</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>io.github.jockerxb.Deckfold</string>
<key>CFBundleName</key><string>Deckfold</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<!-- 必须声明，否则取到的 App 名称是英文。界面没有翻译的语言会显示英文界面 + 该语言的 App 名称 -->
<key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string><string>zh-Hant</string></array>
<key>CFBundleAllowMixedLocalizations</key><true/>
<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSAppleEventsUsageDescription</key><string>Deckfold uses Finder to move apps that belong to an administrator to the Trash.</string>
<key>NSHumanReadableCopyright</key><string>GPL-3.0</string>
</dict></plist>
P
codesign --force --sign - "$APP"
if [ "${1:-}" = "--universal" ]; then
  rm -f dist/Deckfold.zip
  ditto -c -k --keepParent --norsrc --noextattr "$APP" dist/Deckfold.zip
fi
echo "OK: $APP"
