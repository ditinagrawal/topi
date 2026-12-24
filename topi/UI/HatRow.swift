import SwiftUI

/// One line of the menu: the hat (click to change it), what it is for, and a
/// switch. The hat picker opens underneath the line.
struct HatRow: View {
    let title: String
    let detail: String
    let hat: Hat
    @Binding var isOn: Bool
    let isPickerOpen: Bool
    let togglePicker: () -> Void
    let pick: (Hat) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Button(action: togglePicker) {
                    HatView(hat: hat, shadow: false)
                        .frame(width: 22, height: 22)
                        .saturation(isOn ? 1 : 0)
                        .opacity(isOn ? 1 : 0.45)
                        .frame(width: MenuMetrics.slot, height: MenuMetrics.slot)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isPickerOpen ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.07))
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Change the hat")
                .accessibilityLabel("Hat: \(hat.name)")
                .accessibilityHint("Opens the hat picker")

                Text(title)
                    .foregroundStyle(isOn ? .primary : .secondary)
                    .help(detail)

                Spacer(minLength: 8)

                Toggle(title, isOn: $isOn)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }

            if isPickerOpen {
                HatPicker(selected: hat, pick: pick)
            }
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.vertical, 3)
    }
}

enum MenuMetrics {
    static let width: CGFloat = 330
    static let inset: CGFloat = 14
    /// Side of the square at the start of every line.
    static let slot: CGFloat = 32
}
