import SwiftUI

struct AllocationControlView: View {
    @ObservedObject var store: MemoryAllocationStore
    @State private var isConfirmingApply = false
    @State private var isConfirmingReset = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Custom GPU memory limit")
                        .font(.headline)
                    Text("Always keeps at least 2 GB outside the GPU ceiling.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text(MemoryFormatting.gibibytes(fromMB: store.selectedLimitMB))
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }

            if let snapshot = store.snapshot, store.maximumSelectableGB >= 1 {
                MemoryAllocationBar(
                    selectedMemoryMB: store.selectedLimitMB,
                    totalMemoryMB: snapshot.totalMemoryMB
                )

                Slider(
                    value: $store.selectedLimitGB,
                    in: 1...Double(store.maximumSelectableGB),
                    step: 1
                )
                .disabled(!snapshot.isSupported || store.isBusy)

                HStack {
                    Text("1 GB")
                    Spacer()
                    Text("\(store.maximumSelectableGB) GB max")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if !store.presetsGB.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(store.presetsGB, id: \.self) { preset in
                            Button("\(preset) GB") {
                                store.selectPreset(preset)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }

                HStack(alignment: .center) {
                    Label(
                        "\(MemoryFormatting.gibibytes(fromMB: store.reservedSystemMemoryMB)) remains for the system",
                        systemImage: "checkmark.shield"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Spacer()

                    Button {
                        withAnimation(.snappy) {
                            isConfirmingApply = false
                            isConfirmingReset = true
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .help("Restore System Default")
                    .disabled(!store.canRestoreDefault)

                    Button {
                        withAnimation(.snappy) {
                            isConfirmingReset = false
                            isConfirmingApply = true
                        }
                    } label: {
                        if store.isApplying {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text("Apply")
                        }
                    }
                    .modifier(PrimaryActionButtonStyle())
                    .disabled(!store.canApply)
                }

                if isConfirmingApply {
                    inlineConfirmation(
                        title: "Apply \(MemoryFormatting.gibibytes(fromMB: store.selectedLimitMB))?",
                        message: "This changes the kernel GPU memory ceiling. \(MemoryFormatting.gibibytes(fromMB: store.reservedSystemMemoryMB)) remains outside the limit.",
                        actionTitle: "Apply Limit"
                    ) {
                        await store.applySelectedLimit()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if isConfirmingReset {
                    inlineConfirmation(
                        title: "Restore System Default?",
                        message: "This writes 0 to the detected control and lets macOS choose its default behavior.",
                        actionTitle: "Restore Default"
                    ) {
                        await store.restoreSystemDefault()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            } else {
                Label(
                    "A custom limit cannot be selected on this Mac.",
                    systemImage: "exclamationmark.triangle"
                )
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background {
            if #unavailable(macOS 26.0) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.regularMaterial)
            }
        }
        .animation(.snappy, value: isConfirmingApply)
        .animation(.snappy, value: isConfirmingReset)
    }

    private func inlineConfirmation(
        title: String,
        message: String,
        actionTitle: String,
        action: @escaping @MainActor () async -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: "exclamationmark.shield")
                .font(.subheadline.weight(.semibold))

            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Spacer()

                Button("Cancel") {
                    withAnimation(.snappy) {
                        isConfirmingApply = false
                        isConfirmingReset = false
                    }
                }

                Button(actionTitle) {
                    isConfirmingApply = false
                    isConfirmingReset = false
                    Task {
                        await action()
                    }
                }
                .modifier(PrimaryActionButtonStyle())
            }
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.secondary.opacity(0.08))
        }
    }
}

private struct PrimaryActionButtonStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.buttonStyle(.glassProminent)
        } else {
            content.buttonStyle(.borderedProminent)
        }
    }
}

private struct MemoryAllocationBar: View {
    let selectedMemoryMB: Int
    let totalMemoryMB: Int

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { proxy in
                let selectedRatio = min(
                    max(Double(selectedMemoryMB) / Double(max(totalMemoryMB, 1)), 0),
                    1
                )

                HStack(spacing: 0) {
                    Color.accentColor
                        .frame(width: proxy.size.width * selectedRatio)
                    Color.blue.opacity(0.55)
                }
                .clipShape(Capsule())
            }
            .frame(height: 12)

            HStack {
                Label("GPU ceiling", systemImage: "square.fill")
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Label("System remainder", systemImage: "square.fill")
                    .foregroundStyle(Color.blue)
            }
            .font(.caption)
        }
    }
}
