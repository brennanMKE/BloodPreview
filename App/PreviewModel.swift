import AppKit
import Observation
import UniformTypeIdentifiers

@MainActor @Observable
final class PreviewModel {
    private(set) var fileURL: URL?
    private(set) var page: PreviewPage?
    var errorMessage: String?

    var settings = SettingsStore.load() {
        didSet {
            guard settings != oldValue else { return }
            SettingsStore.save(settings)
            render()
        }
    }

    @ObservationIgnored private var source = Data(sample.utf8)

    var title: String { fileURL?.lastPathComponent ?? "Sample" }

    init() {
        render()
    }

    func open(_ url: URL) {
        do {
            source = try Data(contentsOf: url)
            fileURL = url
            NSDocumentController.shared.noteNewRecentDocumentURL(url)
            render()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reload() {
        if let fileURL { open(fileURL) }
    }

    func showSample() {
        source = Data(Self.sample.utf8)
        fileURL = nil
        render()
    }

    func chooseFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [UTType(importedAs: "org.blood-lang.source")]
        if panel.runModal() == .OK, let url = panel.url { open(url) }
    }

    func exportHTML() {
        guard let page else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.html]
        panel.nameFieldStringValue = (fileURL?.deletingPathExtension().lastPathComponent ?? "Sample") + ".html"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try Data(page.html.utf8).write(to: url, options: .atomic)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Starts the custom theme from the theme in use, so that only the differences need choosing.
    func customize() {
        let theme = settings.theme
        var changed = settings
        changed.customLight = theme.light
        changed.customDark = theme.dark
        changed.themeID = Theme.customID
        settings = changed
    }

    private func render() {
        do {
            page = try PreviewPage(source: source, title: title, settings: settings)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static let sample = #"""
    /// A short tour of the colors.
    namespace sample

    const LIMIT: u64 = 20_000

    // Variants, attributes and types
    @derive(Copy)
    pub enum Mood { Calm, Busy }

    @derive(Copy)
    pub struct Drop {
        pub x: f32
        pub y: f32 = 0.0
        pub mood: Mood = .Calm
    }

    /// `20000` as `20,000`.
    pub fn grouped(n: u64) -> str {
        if n < 1000 { return "$n" }
        let rest = n % 1000
        let zeros = if rest < 10 { "00" } else if rest < 100 { "0" } else { "" }
        "${grouped(n / 1000)},$zeros$rest"
    }

    pub fn Drop.fall(mut d: Drop, dt: f32) {
        let speed: f32 = match d.mood { .Calm => 1.5, .Busy => 14.0 }
        d.y += speed * std.f32.min(dt, 0.034)
    }
    """#
}
