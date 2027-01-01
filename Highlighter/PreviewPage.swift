import Foundation

enum PreviewPage {
    /// Quick Look has to answer quickly, so longer files are cut here.
    static let maximumBytes = 512 * 1024

    static func html(for source: Data) throws -> String {
        let isCut = source.count > maximumBytes
        let text = String(decoding: source.prefix(maximumBytes), as: UTF8.self)
        let code = try Highlighter.bundled().html(for: text)
        let note = isCut ? "<p>Only the first 512 KB are shown.</p>" : ""
        return """
        <!DOCTYPE html>
        <html><head><meta charset="utf-8"><style>\(css)</style></head>
        <body><pre>\(code)</pre>\(note)</body></html>
        """
    }

    private static let css = """
    :root { color-scheme: light dark; }
    body { margin: 0; padding: 14px 18px; background: #ffffff; color: #1f2328; }
    pre { margin: 0; font: 12px/1.5 ui-monospace, Menlo, monospace; white-space: pre-wrap; overflow-wrap: anywhere; tab-size: 4; }
    p { font: 12px -apple-system; opacity: .6; }
    .comment { color: #66707b; } .doc { color: #4f7358; }
    .string { color: #b3261e; } .escape { color: #9a5b00; }
    .number { color: #1c50c8; } .keyword { color: #a3219a; }
    .type { color: #0b6e75; } .function { color: #3b4fb8; }
    .member { color: #7a4b00; } .attribute { color: #8a5a00; }
    .operator { color: #57606a; }
    @media (prefers-color-scheme: dark) {
      body { background: #1e1f24; color: #dfe1e5; }
      .comment { color: #8b939e; } .doc { color: #8fb996; }
      .string { color: #ff8a80; } .escape { color: #f2b56b; }
      .number { color: #9db8ff; } .keyword { color: #f58fd8; }
      .type { color: #7fd6d9; } .function { color: #a9b9ff; }
      .member { color: #e6c07b; } .attribute { color: #e0ac5c; }
      .operator { color: #aab1bb; }
    }
    """
}
