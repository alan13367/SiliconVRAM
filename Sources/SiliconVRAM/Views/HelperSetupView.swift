import SwiftUI

struct HelperSetupView: View {
    @ObservedObject var store: MemoryAllocationStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(store.helperStatus.title, systemImage: "lock.shield")
                .font(.headline)

            Text(store.helperStatus.detail)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                if store.helperStatus == .requiresApproval {
                    Button("Open Login Items") {
                        store.openHelperSettings()
                    }
                    .modifier(HelperActionButtonStyle())
                } else {
                    Button("Install Helper") {
                        store.installHelper()
                    }
                    .modifier(HelperActionButtonStyle())
                    .disabled(store.isBusy)
                }

                Spacer()

                Button {
                    Task {
                        await store.refresh()
                    }
                } label: {
                    Label("Check Again", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
            }
        }
        .padding(16)
        .modifier(HelperSetupSurface())
    }
}

private struct HelperActionButtonStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

private struct HelperSetupSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(
                .regular.tint(.orange.opacity(0.18)).interactive(),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        } else {
            content.background(
                .regularMaterial,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        }
    }
}
