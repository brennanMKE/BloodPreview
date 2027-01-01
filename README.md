![Blood Preview: Quick Look for Blood source files](Artwork/banner.png)

# Blood Preview

Quick Look previews with syntax coloring for [Blood](https://blood-lang.org) source files (`.blood`) on macOS 15 or later.
Select a file in Finder and press Space.

Open the app to choose how the previews look:

- Six themes, each with light and dark colors: Platelets (red and white), Plasma (gold), Hemerythrin (violet),
  Hemocyanin (blue), Biliverdin (green) and O Negative (high contrast)
- A custom theme with your own colors
- Match the system's appearance, or always use light or dark
- Text size, line numbers and line wrapping

The window shows the result as you change it. Open or drop a `.blood` file there to see your own code, and use
File > Export as HTML to save it as a web page with its colors.

## Install

Download the DMG from the [latest release](https://github.com/brennanMKE/BloodPreview/releases/latest), drag Blood Preview
to Applications and open it once. To build it yourself, run `./build.sh install`.

If the preview is plain, open Blood Preview once, run `qlmanage -r; killall Finder`, and check that Blood Preview is on
in System Settings > General > Login Items & Extensions > Quick Look (also in the app's Help menu).

## Source

- `App/` is the app with the settings and the live preview. Its `Info.plist` declares the file type `org.blood-lang.source`.
- `Extension/` is the Quick Look extension.
- `Shared/` turns source into HTML and holds the settings. The themes are in `Theme.swift`.
- `Grammar/` holds Blood's official TextMate grammar (MIT), from `editors/textmate` in
  [anomalyco/blood](https://github.com/anomalyco/blood). Replace the file to update it.
- `project.yml` is the source of the Xcode project. After a change, run `xcodegen`.

`./build.sh test` runs the tests. `build.sh` signs the app for local use only.

## Release

```sh
./release.sh sign       # archive, sign with the Developer ID certificate, check; uploads nothing
./release.sh notarize   # upload to Apple, staple, check; writes dist/BloodPreview-<version>.zip
./release.sh dmg        # make the DMG, sign it, upload it to Apple, staple, check
```

macOS may ask for access to the signing key, so keep the screen unlocked. If `notarize` or
`dmg` is interrupted, run it again: it continues with the same upload.

## License

See [LICENSE](LICENSE). Blood's grammar has its own license, `Grammar/blood-grammar-LICENSE.txt`.
