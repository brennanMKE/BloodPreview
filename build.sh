#!/bin/sh
# ./build.sh          build "build/Blood Preview.app"
# ./build.sh test     run the unit tests
# ./build.sh install  build, then copy the app to /Applications
set -eu
cd "$(dirname "$0")"
app="Blood Preview.app"
run() {
    xcodebuild -quiet -project BloodPreview.xcodeproj -scheme BloodPreview \
        -destination 'platform=macOS' -derivedDataPath build/DerivedData "$@"
}
case "${1:-build}" in
test) run test ;;
build|install)
    run -configuration Release build
    rm -rf "build/$app"
    ditto "build/DerivedData/Build/Products/Release/$app" "build/$app"
    codesign --verify --deep --strict "build/$app"
    echo "Built build/$app"
    if [ "${1:-build}" = install ]; then
        rm -rf "/Applications/$app"
        ditto "build/$app" "/Applications/$app"
        # Only the installed copy may provide the preview.
        lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
        for copy in "build/$app" "build/DerivedData/Build/Products/Release/$app" \
            "build/DerivedData/Build/Products/Debug/$app"; do
            pluginkit -r "$PWD/$copy/Contents/PlugIns/BloodQuickLook.appex" 2>/dev/null || true
            "$lsregister" -u "$PWD/$copy" >/dev/null 2>&1 || true
        done
        "$lsregister" -f "/Applications/$app"
        pluginkit -a "/Applications/$app/Contents/PlugIns/BloodQuickLook.appex"
        echo "Installed /Applications/$app. If the preview does not appear, open the app once."
    fi ;;
*) echo "usage: $0 [build|test|install]" >&2; exit 2 ;;
esac
