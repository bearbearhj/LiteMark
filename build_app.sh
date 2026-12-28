#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

echo "🔨 正在编译 LiteMark (Release)..."
swift build -c release

BUILD_DIR="$(swift build -c release --show-bin-path)"
EXECUTABLE="$BUILD_DIR/LiteMark"
BUNDLE_RES="$BUILD_DIR/LiteMark_LiteMark.bundle"

APP_DIR="$SCRIPT_DIR/build/LiteMark.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
PLUGINS_DIR="$CONTENTS_DIR/PlugIns"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR" "$PLUGINS_DIR"

cp "$EXECUTABLE" "$MACOS_DIR/LiteMark"
strip -x "$MACOS_DIR/LiteMark" 2>/dev/null || true
chmod +x "$MACOS_DIR/LiteMark"

if [ -d "$BUNDLE_RES" ]; then
    cp -R "$BUNDLE_RES" "$RESOURCES_DIR/"
fi

if [ -f "$SCRIPT_DIR/Sources/LiteMark/Resources/AppIcon.icns" ]; then
    cp "$SCRIPT_DIR/Sources/LiteMark/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>en</string>
        <string>zh-Hans</string>
        <string>zh-Hant</string>
    </array>
    <key>CFBundleExecutable</key>
    <string>LiteMark</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.LiteMark</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>LiteMark</string>
    <key>CFBundleDisplayName</key>
    <string>LiteMark</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.2</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>UTExportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeIdentifier</key>
            <string>net.daringfireball.markdown</string>
            <key>UTTypeDescription</key>
            <string>Markdown Document</string>
            <key>UTTypeConformsTo</key>
            <array>
                <string>public.plain-text</string>
            </array>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>md</string>
                    <string>markdown</string>
                    <string>mdown</string>
                    <string>mkd</string>
                </array>
            </dict>
        </dict>
        <dict>
            <key>UTTypeIdentifier</key>
            <string>com.local.litemark.ini</string>
            <key>UTTypeDescription</key>
            <string>INI Configuration File</string>
            <key>UTTypeConformsTo</key>
            <array>
                <string>public.plain-text</string>
            </array>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>ini</string>
                    <string>conf</string>
                    <string>cfg</string>
                    <string>toml</string>
                    <string>env</string>
                    <string>properties</string>
                </array>
            </dict>
        </dict>
        <dict>
            <key>UTTypeIdentifier</key>
            <string>public.yaml</string>
            <key>UTTypeDescription</key>
            <string>YAML Document</string>
            <key>UTTypeConformsTo</key>
            <array>
                <string>public.plain-text</string>
            </array>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>yaml</string>
                    <string>yml</string>
                </array>
            </dict>
        </dict>
    </array>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Markdown Document</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>net.daringfireball.markdown</string>
            </array>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>md</string>
                <string>markdown</string>
                <string>mdown</string>
                <string>mkd</string>
            </array>
        </dict>
        <dict>
            <key>CFBundleTypeName</key>
            <string>Plain Text and Config Document</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>com.local.litemark.ini</string>
                <string>public.plain-text</string>
                <string>public.html</string>
                <string>public.json</string>
                <string>public.xml</string>
            </array>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>txt</string>
                <string>ini</string>
                <string>conf</string>
                <string>cfg</string>
                <string>toml</string>
                <string>env</string>
                <string>html</string>
                <string>htm</string>
                <string>xml</string>
                <string>json</string>
                <string>yaml</string>
                <string>yml</string>
                <string>css</string>
                <string>js</string>
                <string>py</string>
                <string>sh</string>
                <string>log</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

echo "🧩 正在编译 Quick Look 空格键预览扩展 (.appex)..."
APPEX_DIR="$PLUGINS_DIR/LiteMarkQuickLook.appex"
APPEX_CONTENTS="$APPEX_DIR/Contents"
APPEX_MACOS="$APPEX_CONTENTS/MacOS"
mkdir -p "$APPEX_MACOS"

swiftc -O \
    -target arm64-apple-macosx14.0 \
    -application-extension \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework QuickLook \
    -framework QuickLookUI \
    -framework UniformTypeIdentifiers \
    -o "$APPEX_MACOS/LiteMarkQuickLook" \
    "$SCRIPT_DIR/QuickLookExtension/PreviewProvider.swift"

cat > "$APPEX_CONTENTS/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleLocalizations</key>
    <array>
        <string>en</string>
        <string>zh-Hans</string>
        <string>zh-Hant</string>
    </array>
    <key>CFBundleExecutable</key>
    <string>LiteMarkQuickLook</string>
    <key>CFBundleDisplayName</key>
    <string>LiteMarkQuickLook</string>
    <key>CFBundleIdentifier</key>
    <string>com.local.LiteMark.QuickLook</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>LiteMarkQuickLook</string>
    <key>CFBundlePackageType</key>
    <string>XPC!</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.2</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionAttributes</key>
        <dict>
            <key>QLIsDataBasedPreview</key>
            <true/>
            <key>QLSupportsSearchableItems</key>
            <true/>
            <key>QLSupportedContentTypes</key>
            <array>
                <string>net.daringfireball.markdown</string>
                <string>public.markdown</string>
                <string>com.local.litemark.ini</string>
                <string>public.plain-text</string>
                <string>public.utf8-plain-text</string>
                <string>public.text</string>
                <string>public.source-code</string>
                <string>public.json</string>
                <string>public.yaml</string>
                <string>public.xml</string>
                <string>public.shell-script</string>
            </array>
        </dict>
        <key>NSExtensionPointIdentifier</key>
        <string>com.apple.quicklook.preview</string>
        <key>NSExtensionPrincipalClass</key>
        <string>LiteMarkQuickLookProvider</string>
    </dict>
</dict>
</plist>
EOF

# 签名：先签内部扩展，再签主应用
codesign --force --sign - --entitlements "$SCRIPT_DIR/QuickLookExtension/extension.entitlements" "$APPEX_MACOS/LiteMarkQuickLook"
codesign --force --sign - --entitlements "$SCRIPT_DIR/QuickLookExtension/extension.entitlements" "$APPEX_DIR"
codesign --force --sign - "$APP_DIR"

echo "🔌 正在自动安装到 /Applications/LiteMark.app 并注册系统服务..."
INSTALL_DIR="/Applications/LiteMark.app"
rm -rf "$INSTALL_DIR"
cp -R "$APP_DIR" "$INSTALL_DIR"
touch "$INSTALL_DIR"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$INSTALL_DIR" >/dev/null 2>&1 || true
pluginkit -a "$INSTALL_DIR/Contents/PlugIns/LiteMarkQuickLook.appex" >/dev/null 2>&1 || true
pluginkit -e use -i com.local.LiteMark.QuickLook >/dev/null 2>&1 || true
qlmanage -r >/dev/null 2>&1 || true
qlmanage -r cache >/dev/null 2>&1 || true

echo "✅ 打包并安装完成: $INSTALL_DIR"
ls -lh "$INSTALL_DIR/Contents/MacOS/LiteMark" "$INSTALL_DIR/Contents/PlugIns/LiteMarkQuickLook.appex/Contents/MacOS/LiteMarkQuickLook"
