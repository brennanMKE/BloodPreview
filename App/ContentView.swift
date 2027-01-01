import SwiftUI

struct ContentView: View {
    @Bindable var model: PreviewModel

    var body: some View {
        HStack(spacing: 0) {
            SettingsPanel(model: model)
                .frame(width: 300)
            Divider()
            if let page = model.page {
                PageView(page: page)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 720, minHeight: 440)
        .navigationTitle(model.title)
        .toolbar {
            Button("Open", systemImage: "folder") { model.chooseFile() }
                .help("Open a .blood file")
            Button("Export as HTML", systemImage: "square.and.arrow.up") { model.exportHTML() }
                .help("Save this page with its colors")
        }
        .onOpenURL { model.open($0) }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first(where: { $0.pathExtension == "blood" }) else { return false }
            model.open(url)
            return true
        }
        .alert("Blood Preview couldn’t do that", isPresented: Binding(
            get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("OK") {}
        } message: {
            Text(model.errorMessage ?? "")
        }
    }
}
