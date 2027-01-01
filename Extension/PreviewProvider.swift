import QuickLookUI
import UniformTypeIdentifiers

final class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    func providePreview(for request: QLFilePreviewRequest) async throws -> QLPreviewReply {
        let source = try Data(contentsOf: request.fileURL, options: .mappedIfSafe)
        let html = try PreviewPage(
            source: source, title: request.fileURL.lastPathComponent, settings: SettingsStore.load()
        ).html
        let reply = QLPreviewReply(dataOfContentType: .html, contentSize: CGSize(width: 900, height: 800)) { _ in
            Data(html.utf8)
        }
        reply.stringEncoding = .utf8
        reply.title = request.fileURL.lastPathComponent
        return reply
    }
}
