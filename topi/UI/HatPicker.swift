import SwiftUI

/// A grid of every hat, like an emoji picker. The current one is highlighted.
struct HatPicker: View {
    let selected: Hat
    let pick: (Hat) -> Void

    private static let columns = 7
    private static let cell: CGFloat = 38
    private static let gap: CGFloat = 4

    private var rows: [[Hat]] {
        let hats = Hat.allCases
        return stride(from: 0, to: hats.count, by: Self.columns).map {
            Array(hats[$0..<min($0 + Self.columns, hats.count)])
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            ForEach(rows, id: \.first) { row in
                HStack(spacing: Self.gap) {
                    ForEach(row) { hat in
                        cell(for: hat)
                    }
                }
            }
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.05)))
    }

    private func cell(for hat: Hat) -> some View {
        let isSelected = hat == selected
        return Button {
            pick(hat)
        } label: {
            HatView(hat: hat, shadow: false)
                .frame(width: 24, height: 24)
                .frame(width: Self.cell, height: Self.cell)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isSelected ? Color.accentColor.opacity(0.22) : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.accentColor, lineWidth: isSelected ? 1.5 : 0)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(hat.name)
        .accessibilityLabel(hat.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
