import SwiftUI

@main
struct BloodPreviewApp: App {
    @State private var model = PreviewModel()

    var body: some Scene {
        Window("Blood Preview", id: "main") {
            ContentView(model: model)
        }
        .defaultSize(width: 980, height: 680)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open…") { model.chooseFile() }.keyboardShortcut("o")
                Button("Show Sample") { model.showSample() }.disabled(model.fileURL == nil)
                Button("Reload from Disk") { model.reload() }.keyboardShortcut("r").disabled(model.fileURL == nil)
            }
            CommandGroup(replacing: .saveItem) {
                Button("Export as HTML…") { model.exportHTML() }.keyboardShortcut("e")
            }
            CommandGroup(replacing: .help) {
                Button("Quick Look Extension Settings…") { openExtensionSettings() }
                Link("Blood Website", destination: URL(string: "https://blood-lang.org")!)
            }
        }
    }

    private func openExtensionSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences")!)
    }
}
