import Foundation
import Testing

struct HighlighterTests {
    private func style(of piece: String, in source: String) throws -> String? {
        let tokens = try Highlighter.bundled().tokens(in: source)
        return try #require(tokens.first { $0.text.contains(piece) }, "\(piece) is missing in \(tokens)").style
    }

    @Test func declaration() throws {
        let source = "pub fn Swarm.scatter(n: u64) -> Swarm {\n"
        #expect(try style(of: "pub", in: source) == "keyword")
        #expect(try style(of: "scatter", in: source) == "function")
        #expect(try style(of: "u64", in: source) == "type")
    }

    @Test func comments() throws {
        #expect(try style(of: "why", in: "/// why\nlet x = 1\n") == "doc")
        #expect(try style(of: "let", in: "// fn\nlet x = 1\n") == "keyword")
    }

    @Test func attributeEndsAtTheLine() throws {
        #expect(try style(of: "derive", in: "@derive(Copy)\nlet x = 1\n") == "attribute")
        #expect(try style(of: "let", in: "@inline\nlet x = 1\n") == "keyword")
    }

    @Test func interpolation() throws {
        let source = "let s = \"a ${f(1)} b $name\" let"
        #expect(try style(of: "a ", in: source) == "string")
        #expect(try style(of: "1", in: source) == "number")
        #expect(try style(of: " b ", in: source) == "string")
        #expect(try style(of: "$name", in: source) == "escape")
        #expect(try Highlighter.bundled().tokens(in: source).last?.style == "keyword")
    }

    @Test func rawStringNeedsItsOwnEnd() throws {
        let source = "r#\"one \" two\"# let"
        #expect(try style(of: " two", in: source) == "string")
        #expect(try Highlighter.bundled().tokens(in: source).last?.style == "keyword")
    }

    @Test func blockStringSpansLines() throws {
        let source = "let s = \"\"\"\n  fn\n  \"\"\"\nlet"
        #expect(try style(of: "fn", in: source) == "string")
        #expect(try Highlighter.bundled().tokens(in: source).last?.style == "keyword")
    }

    @Test func htmlIsEscaped() throws {
        let html = try Highlighter.bundled().html(for: "// <script>&\n")
        #expect(html.contains("&lt;script&gt;&amp;"))
    }

    /// Set TEST_RUNNER_BLOOD_SAMPLES to a folder to run every .blood file in it, and
    /// TEST_RUNNER_BLOOD_OUTPUT to a folder to keep the pages.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["BLOOD_SAMPLES"] != nil))
    func samplesKeepTheirText() throws {
        let environment = ProcessInfo.processInfo.environment
        let root = URL(fileURLWithPath: try #require(environment["BLOOD_SAMPLES"]))
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }.filter { $0.pathExtension == "blood" }
        #expect(!files.isEmpty)
        for file in files {
            let data = try Data(contentsOf: file)
            let text = String(decoding: data, as: UTF8.self)
            var tokens: [(text: String, style: String?)] = []
            let time = try ContinuousClock().measure { tokens = try Highlighter.bundled().tokens(in: text) }
            #expect(tokens.map(\.text).joined() == text, "\(file.path)")
            print("SAMPLE \(file.lastPathComponent) \(data.count) bytes, \(tokens.count) tokens, \(time)")
            if let output = environment["BLOOD_OUTPUT"] {
                try PreviewPage(source: data, title: file.lastPathComponent, settings: Settings()).html.write(
                    toFile: "\(output)/\(file.lastPathComponent).html", atomically: true, encoding: .utf8)
            }
        }
    }
}
