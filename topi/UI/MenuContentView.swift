import AppKit
import SwiftUI

/// The window that opens from the menu bar icon.
struct MenuContentView: View {
    @Bindable var settings: TopiSettings
    let resolver: HatResolver
    let loginItem: LoginItem

    /// Which line has its hat picker open. Only one at a time.
    @State private var openPicker: PickerSlot?

    private enum PickerSlot: Hashable {
        case trigger(Trigger)
        case always
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()

            sectionTitle("Wear a hat when")
            ForEach(Trigger.allCases) { trigger in
                HatRow(
                    title: trigger.title,
                    detail: trigger.detail,
                    hat: settings.hat(for: trigger),
                    isOn: Binding(get: { settings.isOn(trigger) }, set: { settings.setOn($0, for: trigger) }),
                    isPickerOpen: openPicker == .trigger(trigger),
                    togglePicker: { toggle(.trigger(trigger)) },
                    pick: { hat in
                        settings.setHat(hat, for: trigger)
                        resolver.preview(hat)
                    }
                )
            }

            Divider().padding(.vertical, 6)

            HatRow(
                title: "Always wear a hat",
                detail: "Keeps a hat on the pointer when nothing else is going on.",
                hat: settings.alwaysHat,
                isOn: $settings.alwaysShowHat,
                isPickerOpen: openPicker == .always,
                togglePicker: { toggle(.always) },
                pick: { hat in
                    settings.alwaysHat = hat
                    resolver.preview(hat)
                }
            )
            sizeRow
            loginRow

            Divider().padding(.top, 6)
            quitRow
        }
        .frame(width: MenuMetrics.width)
        .onAppear { loginItem.refresh() }
        .onChange(of: settings.hatSize) {
            // Show the new size on the pointer straight away.
            resolver.preview(resolver.hat ?? settings.hat(for: .capsLock))
        }
    }

    private func toggle(_ slot: PickerSlot) {
        openPicker = openPicker == slot ? nil : slot
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 10) {
            HatView(hat: .crown, shadow: false)
                .frame(width: 26, height: 26)
                .frame(width: MenuMetrics.slot, height: MenuMetrics.slot)
            VStack(alignment: .leading, spacing: 1) {
                Text("Topi").font(.headline)
                Text("A hat for every moment.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.vertical, 10)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, MenuMetrics.inset)
            .padding(.top, 10)
            .padding(.bottom, 4)
    }

    private func symbolSlot(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.secondary)
            .frame(width: MenuMetrics.slot, height: MenuMetrics.slot)
            .accessibilityHidden(true)
    }

    private var sizeRow: some View {
        HStack(spacing: 10) {
            symbolSlot("arrow.up.left.and.arrow.down.right")
            Text("Hat size")
                .fixedSize()
                .layoutPriority(1)
            Spacer(minLength: 8)
            Picker("Hat size", selection: $settings.hatSize) {
                ForEach(HatSize.allCases) { size in
                    Text(size.label).tag(size)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.small)
            .fixedSize()
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.vertical, 3)
    }

    private var loginRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 10) {
                symbolSlot("power")
                Text("Start Topi at login")
                Spacer(minLength: 8)
                Toggle("Start Topi at login",
                       isOn: Binding(get: { loginItem.isEnabled }, set: { loginItem.setEnabled($0) }))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
            if let note = loginItem.note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, MenuMetrics.slot + 10)
            }
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.vertical, 3)
    }

    private var quitRow: some View {
        Button {
            NSApplication.shared.terminate(nil)
        } label: {
            HStack {
                Text("Quit Topi")
                Spacer()
                Text("⌘Q").foregroundStyle(.tertiary)
            }
            .padding(.horizontal, MenuMetrics.inset)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("q")
    }
}
