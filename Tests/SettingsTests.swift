import Foundation
import Testing

struct SettingsTests {
    @Test func survivesARoundTrip() throws {
        var settings = Settings()
        settings.themeID = Theme.customID
        settings.customDark[.keyword] = "#123456"
        settings.showsLineNumbers = true
        let copy = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(settings))
        #expect(copy == settings)
        #expect(copy.theme.dark[.keyword] == "#123456")
    }

    @Test func unreadableValuesFallBack() throws {
        let json = #"{"themeID": "gone", "fontSize": 900, "appearance": "sepia", "wrapsLines": false}"#
        let settings = try JSONDecoder().decode(Settings.self, from: Data(json.utf8))
        #expect(settings.theme == Theme.builtIn[0])
        #expect(settings.fontSize == 24)
        #expect(settings.appearance == .automatic)
        #expect(!settings.wrapsLines)
    }

    @Test func onlyColorsReachTheStyle() throws {
        let json = #"{"colors": {"keyword": "red; } body { display: none"}}"#
        var palette = try JSONDecoder().decode(Palette.self, from: Data(json.utf8))
        palette[.text] = "</style>"
        #expect(!palette.css.contains("display"))
        #expect(!palette.css.contains("</style>"))
    }

    @Test func appearanceChoosesThePalette() {
        var settings = Settings()
        #expect(PreviewPage.css(for: settings).contains("prefers-color-scheme: dark"))
        settings.appearance = .dark
        let css = PreviewPage.css(for: settings)
        #expect(!css.contains("prefers-color-scheme"))
        #expect(css.contains(settings.theme.dark[.background]))
        #expect(!css.contains(settings.theme.light[.string]))
    }

    @Test func eachLineIsNumberedOnce() throws {
        let source = "let s = \"\"\"\n  a\n\n  \"\"\"\nlet x = 1"
        let html = try Highlighter.bundled().html(for: source, linesInBlocks: true)
        #expect(html.components(separatedBy: "<div class=\"line\">").count - 1 == 5)
        let text = html.replacing(/<[^>]+>/, with: "")
        #expect(text == source)
    }

    @Test(arguments: Theme.builtIn)
    func themesAreReadable(theme: Theme) {
        for (name, palette) in [("light", theme.light), ("dark", theme.dark)] {
            for role in ColorRole.allCases where role != .background {
                let ratio = contrast(palette[role], palette[.background])
                #expect(ratio >= 4.5, "\(theme.name) \(name) \(role): \(ratio)")
            }
        }
    }

    private func contrast(_ one: String, _ other: String) -> Double {
        func luminance(_ hex: String) -> Double {
            let value = Int(hex.dropFirst(), radix: 16)!
            let parts = [value >> 16, value >> 8 & 255, value & 255].map { part -> Double in
                let level = Double(part) / 255
                return level <= 0.04045 ? level / 12.92 : pow((level + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        let pair = [luminance(one), luminance(other)].sorted()
        return (pair[1] + 0.05) / (pair[0] + 0.05)
    }
}
