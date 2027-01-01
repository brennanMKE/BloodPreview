import SwiftUI
import WebKit

struct PageView: NSViewRepresentable {
    let page: PreviewPage

    final class Coordinator: NSObject, WKNavigationDelegate {
        var shown: PreviewPage?
        var isLoaded = false

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isLoaded = true
            if let shown { setStyle(shown.css, in: webView) }
        }

        func setStyle(_ css: String, in webView: WKWebView) {
            webView.callAsyncJavaScript(
                "document.querySelector('style').textContent = css",
                arguments: ["css": css], in: nil, in: .defaultClient)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.websiteDataStore = .nonPersistent()
        let view = DropThroughWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {
        let coordinator = context.coordinator
        guard coordinator.shown != page else { return }
        let isSameText = coordinator.shown?.body == page.body && coordinator.shown?.title == page.title
        coordinator.shown = page
        // A new style alone keeps the scroll position.
        if isSameText {
            if coordinator.isLoaded { coordinator.setStyle(page.css, in: view) }
        } else {
            coordinator.isLoaded = false
            view.loadHTMLString(page.html, baseURL: nil)
        }
    }
}

/// Leaves dropped files to the window.
private final class DropThroughWebView: WKWebView {
    override func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) {}
}
