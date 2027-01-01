# Blood Preview

Quick Look previews with syntax coloring for [Blood](https://blood-lang.org) source files (`.blood`) on macOS 15 or later.

```sh
./build.sh install
```

Then select a `.blood` file in Finder and press Space. If the preview is still plain, open
Blood Preview once, run
`qlmanage -r; killall Finder`, and check that Blood Preview is on in System Settings >
General > Login Items & Extensions > Quick Look.

- `App/` is the host app. Its `Info.plist` declares the file type `org.blood-lang.source`.
- `Extension/` is the Quick Look extension.
- `Highlighter/` turns source into HTML. The colors are in `PreviewPage.swift`.
- `Grammar/` holds Blood's official TextMate grammar (MIT), from `editors/textmate` in
  [anomalyco/blood](https://github.com/anomalyco/blood). Replace the file to update it.
- `project.yml` is the source of the Xcode project. After a change, run `xcodegen`.

`./build.sh test` runs the tests. `build.sh` signs the app for local use only.

## Release

```sh
./release.sh sign       # archive, sign with the Developer ID certificate, check; uploads nothing
./release.sh notarize   # upload to Apple, staple, check; writes dist/BloodPreview-<version>.zip
```

macOS may ask for access to the signing key, so keep the screen unlocked. If `notarize` is
interrupted, run it again: it continues with the same upload.

## License

See [LICENSE](LICENSE). Blood's grammar has its own license, `Grammar/blood-grammar-LICENSE.txt`.
