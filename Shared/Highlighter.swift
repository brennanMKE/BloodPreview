import Foundation

final class Highlighter {
    enum Failure: Error {
        case missingGrammar
        case unknownInclude(String)
    }

    /// A rule with its includes resolved on demand, because the grammar refers to itself.
    private final class Node {
        let rule: Grammar.Rule
        let start: NSRegularExpression
        lazy var children: [Node] = []
        var isExpanded = false

        init(rule: Grammar.Rule, start: NSRegularExpression) {
            self.rule = rule
            self.start = start
        }
    }

    private struct Frame {
        let node: Node?
        let end: NSRegularExpression?
        let children: [Node]
    }

    private let grammar: Grammar
    private var named: [String: [Node]] = [:]
    private var expressions: [String: NSRegularExpression] = [:]
    private var top: [Node] = []

    init(grammar: Grammar) throws {
        self.grammar = grammar
        top = try nodes(for: grammar.patterns)
    }

    static func bundled() throws -> Highlighter {
        guard let url = Bundle(for: Highlighter.self).url(forResource: "blood.tmLanguage", withExtension: "json") else {
            throw Failure.missingGrammar
        }
        return try Highlighter(grammar: JSONDecoder().decode(Grammar.self, from: Data(contentsOf: url)))
    }

    /// With `linesInBlocks`, each line is a `div` of its own, which the page numbers.
    func html(for source: String, linesInBlocks: Bool = false) throws -> String {
        func span(_ text: Substring, _ style: String?) -> String {
            let escaped = Self.escape(String(text))
            return style.map { "<span class=\"\($0)\">\(escaped)</span>" } ?? escaped
        }
        let tokens = try tokens(in: source)
        guard linesInBlocks else { return tokens.map { span($0.text[...], $0.style) }.joined() }

        var html = ""
        var line = ""
        for token in tokens {
            var rest = token.text[...]
            while let end = rest.firstIndex(of: "\n") {
                let next = rest.index(after: end)
                html += "<div class=\"line\">\(line)\(span(rest[..<next], token.style))</div>"
                line = ""
                rest = rest[next...]
            }
            if !rest.isEmpty { line += span(rest, token.style) }
        }
        return line.isEmpty ? html : html + "<div class=\"line\">\(line)</div>"
    }

    static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    func tokens(in source: String) throws -> [(text: String, style: String?)] {
        let text = source.replacingOccurrences(of: "\r\n", with: "\n") as NSString
        var result: [(text: String, style: String?)] = []
        var stack = [Frame(node: nil, end: nil, children: top)]
        var start = 0
        while start < text.length {
            let range = text.lineRange(for: NSRange(location: start, length: 0))
            let line = text.substring(with: range)
            for token in try tokenize(line, isFirst: start == 0, stack: &stack) {
                if let last = result.last, last.style == token.style {
                    result[result.count - 1].text += token.text
                } else {
                    result.append(token)
                }
            }
            start = NSMaxRange(range)
        }
        return result
    }

    private func tokenize(
        _ line: String, isFirst: Bool, stack: inout [Frame]
    ) throws -> [(text: String, style: String?)] {
        let text = line as NSString
        var styles = [String?](repeating: nil, count: text.length)
        var found: [ObjectIdentifier: NSTextCheckingResult?] = [:]
        var position = 0

        func next(_ expression: NSRegularExpression) -> NSTextCheckingResult? {
            let id = ObjectIdentifier(expression)
            if let known = found[id], known == nil || known!.range.location >= position { return known }
            let match = expression.firstMatch(
                in: line,
                options: [.withTransparentBounds, .withoutAnchoringBounds],
                range: NSRange(location: position, length: text.length - position)
            )
            found[id] = .some(match)
            return match
        }

        func paint(_ range: NSRange, _ style: String?) {
            guard range.location != NSNotFound else { return }
            for index in range.location..<NSMaxRange(range) { styles[index] = style }
        }

        func paint(_ match: NSTextCheckingResult, _ captures: [String: Grammar.Capture]?) {
            for (key, capture) in captures ?? [:] {
                guard let group = Int(key), group < match.numberOfRanges, let name = capture.name else { continue }
                paint(match.range(at: group), Self.style(for: name))
            }
        }

        func enclosingStyle() -> String? {
            for frame in stack.reversed() {
                guard let name = frame.node?.rule.name else { continue }
                if name.hasPrefix("meta.embedded") { return nil }
                if let style = Self.style(for: name) { return style }
            }
            return nil
        }

        while position < text.length {
            let frame = stack[stack.count - 1]
            var best = frame.end.flatMap(next)
            var bestNode: Node?
            for node in frame.children {
                if !isFirst, node.start.pattern.hasPrefix("\\A") { continue }
                guard let match = next(node.start) else { continue }
                if best == nil || match.range.location < best!.range.location {
                    best = match
                    bestNode = node
                }
            }

            let outer = enclosingStyle()
            guard let match = best else {
                paint(NSRange(location: position, length: text.length - position), outer)
                break
            }
            paint(NSRange(location: position, length: match.range.location - position), outer)
            position = NSMaxRange(match.range)

            guard let node = bestNode else {
                paint(match.range, outer)
                paint(match, frame.node?.rule.endCaptures)
                stack.removeLast()
                continue
            }
            if let end = node.rule.end {
                stack.append(Frame(
                    node: node,
                    end: try expression(Self.substitute(end, from: match, in: text)),
                    children: try children(of: node)
                ))
                paint(match.range, enclosingStyle())
                paint(match, node.rule.beginCaptures)
            } else {
                paint(match.range, node.rule.name.flatMap(Self.style) ?? outer)
                paint(match, node.rule.captures)
                if match.range.length == 0 {
                    paint(NSRange(location: position, length: 1), outer)
                    position += 1
                }
            }
        }

        var tokens: [(text: String, style: String?)] = []
        var start = 0
        while start < styles.count {
            var end = start + 1
            while end < styles.count, styles[end] == styles[start] { end += 1 }
            tokens.append((text.substring(with: NSRange(location: start, length: end - start)), styles[start]))
            start = end
        }
        return tokens
    }

    private func children(of node: Node) throws -> [Node] {
        if !node.isExpanded {
            node.children = try nodes(for: node.rule.patterns ?? [])
            node.isExpanded = true
        }
        return node.children
    }

    private func nodes(for rules: [Grammar.Rule]) throws -> [Node] {
        try rules.flatMap { rule -> [Node] in
            if let include = rule.include {
                if include == "$self" { return top.isEmpty ? try nodes(for: grammar.patterns) : top }
                if let known = named[include] { return known }
                guard let target = grammar.repository[String(include.dropFirst())] else {
                    throw Failure.unknownInclude(include)
                }
                let resolved = try nodes(for: [target])
                named[include] = resolved
                return resolved
            }
            if let pattern = rule.match ?? rule.begin {
                return [Node(rule: rule, start: try expression(pattern))]
            }
            return try nodes(for: rule.patterns ?? [])
        }
    }

    private func expression(_ pattern: String) throws -> NSRegularExpression {
        if let known = expressions[pattern] { return known }
        let made = try NSRegularExpression(pattern: pattern)
        expressions[pattern] = made
        return made
    }

    /// An end pattern can refer to what its begin pattern captured, as in `"\2` for raw strings.
    private static func substitute(_ end: String, from match: NSTextCheckingResult, in line: NSString) -> String {
        var result = end
        for group in 1..<max(match.numberOfRanges, 1) where result.contains("\\\(group)") {
            let range = match.range(at: group)
            let value = range.location == NSNotFound ? "" : line.substring(with: range)
            result = result.replacingOccurrences(
                of: "\\\(group)", with: NSRegularExpression.escapedPattern(for: value))
        }
        return result
    }

    private static let styles: [(prefix: String, style: String)] = [
        ("comment.line.documentation", "doc"),
        ("comment", "comment"),
        ("constant.character.escape", "escape"),
        ("constant.character", "string"),
        ("constant.numeric", "number"),
        ("constant.language", "number"),
        ("string", "string"),
        ("punctuation.section.embedded", "escape"),
        ("variable.interpolation", "escape"),
        ("variable.language", "keyword"),
        ("variable.other.enummember", "member"),
        ("punctuation.definition.annotation", "attribute"),
        ("entity.name.attribute", "attribute"),
        ("entity.name.function", "function"),
        ("entity.name.type", "type"),
        ("support.type", "type"),
        ("storage", "keyword"),
        ("keyword.operator", "operator"),
        ("keyword", "keyword"),
    ]

    private static func style(for scope: String) -> String? {
        styles.first { scope.hasPrefix($0.prefix) }?.style
    }
}
