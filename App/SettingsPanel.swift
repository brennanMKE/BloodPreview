import SwiftUI

struct SettingsPanel: View {
    @Bindable var model: PreviewModel
    @Environment(\.colorScheme) private var systemScheme
    @State private var editsDark: Bool?

    private var isEditingDark: Bool {
        switch model.settings.appearance {
        case .automatic: editsDark ?? (systemScheme == .dark)
        case .light: false
        case .dark: true
        }
    }

    var body: some View {
        Form {
            Section("Colors") {
                Picker("Theme", selection: $model.settings.themeID) {
                    ForEach(Theme.builtIn) { Text($0.name).tag($0.id) }
                    Divider()
                    Text("Custom").tag(Theme.customID)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Swatches(theme: model.settings.theme)
                    Text(model.settings.theme.summary).font(.callout).foregroundStyle(.secondary)
                }
                Picker("Appearance", selection: $model.settings.appearance) {
                    Text("Match System").tag(Settings.Appearance.automatic)
                    Text("Light").tag(Settings.Appearance.light)
                    Text("Dark").tag(Settings.Appearance.dark)
                }
                if model.settings.themeID != Theme.customID {
                    Button("Customize These Colors") { model.customize() }
                        .help("Copies this theme to the Custom theme and replaces the colors there")
                }
            }

            if model.settings.themeID == Theme.customID {
                Section("Custom colors") {
                    if model.settings.appearance == .automatic {
                        Picker("Edit", selection: Binding(get: { isEditingDark }, set: { editsDark = $0 })) {
                            Text("Light").tag(false)
                            Text("Dark").tag(true)
                        }
                        .pickerStyle(.segmented)
                    }
                    ForEach(ColorRole.allCases, id: \.self) { role in
                        ColorPicker(role.title, selection: color(for: role), supportsOpacity: false)
                    }
                }
            }

            Section("Text") {
                LabeledContent("Size") {
                    Stepper(
                        "\(Int(model.settings.fontSize)) pt", value: $model.settings.fontSize,
                        in: Settings.fontSizes, step: 1)
                }
                Toggle("Line numbers", isOn: $model.settings.showsLineNumbers)
                Toggle("Wrap long lines", isOn: $model.settings.wrapsLines)
            }

            Section {
                Button("Restore Defaults") { model.settings = Settings() }
            } footer: {
                Text("Quick Look in Finder uses these settings the next time you press Space.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func color(for role: ColorRole) -> Binding<Color> {
        let isDark = isEditingDark
        return Binding {
            let palette = isDark ? model.settings.customDark : model.settings.customLight
            return Color(hex: palette[role])
        } set: { color in
            guard let hex = color.hex else { return }
            if isDark {
                model.settings.customDark[role] = hex
            } else {
                model.settings.customLight[role] = hex
            }
        }
    }
}

private struct Swatches: View {
    let theme: Theme
    private let roles: [ColorRole] = [.keyword, .type, .function, .string, .number, .member, .comment]

    var body: some View {
        HStack(spacing: 8) {
            strip(theme.light)
            strip(theme.dark)
        }
        .accessibilityHidden(true)
    }

    private func strip(_ palette: Palette) -> some View {
        HStack(spacing: 4) {
            ForEach(roles, id: \.self) { Circle().fill(Color(hex: palette[$0])).frame(width: 9, height: 9) }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(Color(hex: palette[.background]), in: .rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.separator) }
    }
}

private extension Color {
    init(hex: String) {
        let value = Int(hex.dropFirst(), radix: 16) ?? 0
        self.init(
            .sRGB, red: Double(value >> 16 & 255) / 255, green: Double(value >> 8 & 255) / 255,
            blue: Double(value & 255) / 255)
    }

    var hex: String? {
        guard let color = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        let parts = [color.redComponent, color.greenComponent, color.blueComponent]
            .map { Int((min(max($0, 0), 1) * 255).rounded()) }
        return String(format: "#%02x%02x%02x", parts[0], parts[1], parts[2])
    }
}
