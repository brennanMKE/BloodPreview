import Foundation

struct PreviewPage: Equatable {
    /// Quick Look has to answer quickly, so longer files are cut here.
    static let maximumBytes = 512 * 1024

    let title: String
    let css: String
    let body: String

    init(source: Data, title: String, settings: Settings) throws {
        let text = String(decoding: source.prefix(Self.maximumBytes), as: UTF8.self)
        let code = try Highlighter.bundled().html(for: text, linesInBlocks: settings.showsLineNumbers)
        let note = source.count > Self.maximumBytes ? "<p>Only the first 512 KB are shown.</p>" : ""
        self.title = title
        body = "<pre>\(code)</pre>\(note)"
        css = Self.css(for: settings)
    }

    var html: String {
        """
        <!DOCTYPE html>
        <html><head><meta charset="utf-8"><title>\(Highlighter.escape(title))</title><style>\(css)</style></head>
        <body>\(body)</body></html>
        """
    }

    static func css(for settings: Settings) -> String {
        let theme = settings.theme
        let colors = switch settings.appearance {
        case .automatic:
            ":root { color-scheme: light dark; }\n\(theme.light.css)\n"
                + "@media (prefers-color-scheme: dark) {\n\(theme.dark.css)\n}"
        case .light: ":root { color-scheme: light; }\n\(theme.light.css)"
        case .dark: ":root { color-scheme: dark; }\n\(theme.dark.css)"
        }
        let wrapping = settings.wrapsLines ? "white-space: pre-wrap; overflow-wrap: anywhere;" : "white-space: pre;"
        return """
        body { margin: 0; padding: 14px 18px; }
        pre { margin: 0; font: \(settings.fontSize)px/1.5 ui-monospace, Menlo, monospace; \(wrapping) tab-size: 4; }
        p { font: 12px -apple-system; opacity: .6; }
        pre { counter-reset: line; }
        .line { position: relative; padding-left: 6ch; }
        .line::before { counter-increment: line; content: counter(line); position: absolute; left: 0; width: 4ch;
          text-align: right; opacity: .5; -webkit-user-select: none; user-select: none; }
        \(colors)
        """
    }
}
