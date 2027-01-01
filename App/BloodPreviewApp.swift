import SwiftUI

@main
struct BloodPreviewApp: App {
    var body: some Scene {
        Window("Blood Preview", id: "main") {
            VStack(spacing: 12) {
                Text("Blood Preview is ready").font(.title2.bold())
                Text("Select a .blood file in Finder and press Space. You can quit this app; the preview keeps working.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            .padding(32)
            .frame(width: 380)
        }
        .windowResizability(.contentSize)
    }
}
