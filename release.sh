#!/bin/zsh
# ./release.sh sign       archive, sign with Developer ID and check; uploads nothing
# ./release.sh notarize   upload the signed app once, staple it, check it and zip it
# ./release.sh dmg        make a disk image of that app, then sign, upload, staple and check it
#
# It never creates, changes or downloads certificates or profiles.
set -euo pipefail
cd "${0:a:h}"

# Each of the two release Macs has its own certificate. By fingerprint, because the account has look-alikes.
identities=(
    B3D61A3414743127561307C4188B27B31BD0C4D1  # Mac mini
    3174FF2E723499A1FFC24B0BA62F5342A37F73C9  # MacBook Air, expires 2027-02-01
)
team=XV8BAAVZ6V
key_id="${NOTARY_KEY_ID:-DWLP54ACTJ}"
issuer="${NOTARY_ISSUER:-69a6de6e-9f19-47e3-e053-5b8c7c11a4d1}"
key_path="${NOTARY_KEY_PATH:-$HOME/.appstoreconnect/AuthKey_$key_id.p8}"
auth=(--key "$key_path" --key-id "$key_id" --issuer "$issuer")

app="dist/Blood Preview.app"
appex="$app/Contents/PlugIns/BloodQuickLook.appex"
upload=dist/upload.zip

fail() { print -u2 -r -- "error: $1"; exit 1 }

find_identity() {
    local available candidate
    available=$(security find-identity -v -p codesigning)
    for candidate in $identities; do
        [[ $available == *"$candidate"* ]] && { print -r -- "$candidate"; return }
    done
    fail "this Mac has none of the known Developer ID certificates"
}

# The time limit ends a codesign that waits for a Keychain answer nobody gives.
sign() {
    perl -e 'alarm shift; exec @ARGV or die' 180 \
        codesign --force --sign "$identity" --options runtime --timestamp "${@:2}" "$1" \
        || fail "signing failed or timed out: $1. Don't retry before you know why."
}

check_signature() {
    local details entitlements
    details=$(codesign -dvvv "$1" 2>&1)
    entitlements=$(codesign -d --entitlements - --xml "$1" 2>/dev/null)
    [[ $details == *"Authority=Developer ID Application"* ]] || fail "not signed with Developer ID: $1"
    [[ $details == *"TeamIdentifier=$team"* ]] || fail "wrong team: $1"
    [[ $details == *$'\n'"Timestamp="* ]] || fail "no secure timestamp: $1"
    [[ $details == *"flags="*"runtime"* ]] || fail "no hardened runtime: $1"
    if [[ $1 == *.appex ]]; then
        [[ $entitlements == *"com.apple.security.app-sandbox"* && $entitlements == *"shared-preference"* ]] \
            || fail "the extension's entitlements are missing"
    fi
    [[ $entitlements != *"get-task-allow"* ]] || fail "debug entitlement present: $1"
    print -r -- "Signature is correct: ${1:t}"
}

# Uploads a file once. The id is kept, so that running this again continues with the same upload.
notarize() {
    local file=$1 submission=$2 result id state
    [[ -r $key_path ]] || fail "can't read the notary key file: $key_path"
    if [[ ! -s $submission ]]; then
        # Before the upload, so that an interrupted one is never repeated unnoticed.
        [[ ! -e $submission ]] || fail "an upload was started but its id is unknown; see: xcrun notarytool history"
        : > "$submission"
        result=$(xcrun notarytool submit "$file" "${auth[@]}" --output-format json) \
            || fail "upload failed; check: xcrun notarytool history. $result"
        print -r -- "$result" | plutil -extract id raw -o - - > "$submission"
    fi
    id=$(<"$submission")
    print "Submission $id"
    xcrun notarytool wait "$id" "${auth[@]}" --timeout 30m || true
    state=$(xcrun notarytool info "$id" "${auth[@]}" --output-format json | plutil -extract status raw -o - -)
    if [[ $state != Accepted ]]; then
        [[ $state == "In Progress" ]] || xcrun notarytool log "$id" "${auth[@]}" || true
        fail "the status is $state"
    fi
}

check_gatekeeper() {
    local verdict
    verdict=$(spctl -a -vv "${@:2}" "$1" 2>&1) || fail "Gatekeeper: $verdict"
    [[ $verdict == *"source=Notarized Developer ID"* ]] || fail "Gatekeeper: $verdict"
}

case "${1:-}" in
sign)
    identity=$(find_identity)
    print "Signing with $identity"
    rm -rf dist build/release.xcarchive
    mkdir dist
    xcodebuild -quiet -project BloodPreview.xcodeproj -scheme BloodPreview -configuration Release \
        -destination 'generic/platform=macOS' -derivedDataPath build/DerivedData \
        -archivePath build/release.xcarchive archive
    ditto "build/release.xcarchive/Products/Applications/Blood Preview.app" "$app"
    sign "$appex" --entitlements Extension/Extension.entitlements
    sign "$app"
    check_signature "$appex"
    check_signature "$app"
    codesign --verify --deep --strict "$app"
    ditto -c -k --sequesterRsrc --keepParent "$app" "$upload"
    print "Signed $app. Nothing was uploaded."
    ;;
notarize)
    [[ -f $upload ]] || fail "run ./release.sh sign first"
    notarize "$upload" dist/submission-id-app
    xcrun stapler staple "$app"
    xcrun stapler validate "$app"
    check_gatekeeper "$app" -t exec
    version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
    zip="dist/BloodPreview-$version.zip"
    rm -f "$zip"
    ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
    print "Notarized $zip"
    ;;
dmg)
    xcrun stapler validate "$app" || fail "run ./release.sh notarize first"
    version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
    dmg="dist/BloodPreview-$version.dmg"
    # An existing image may already be uploaded, and building it again would need another upload.
    if [[ ! -f $dmg ]]; then
        identity=$(find_identity)
        rm -rf dist/image dist/new.dmg
        mkdir dist/image
        ditto "$app" "dist/image/${app:t}"
        ln -s /Applications dist/image/Applications
        hdiutil create -quiet -volname "Blood Preview" -srcfolder dist/image -fs HFS+ -format UDZO dist/new.dmg
        rm -rf dist/image
        sign dist/new.dmg
        mv dist/new.dmg "$dmg"
    fi
    notarize "$dmg" dist/submission-id-dmg
    xcrun stapler staple "$dmg"
    xcrun stapler validate "$dmg"
    check_gatekeeper "$dmg" -t open --context context:primary-signature
    print "Notarized $dmg"
    ;;
*)
    print -u2 "usage: $0 sign|notarize|dmg"
    exit 2
    ;;
esac
