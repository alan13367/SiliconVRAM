import SwiftUI

struct ContentView: View {
    @ObservedObject var store: MemoryAllocationStore

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header

                    if !store.helperStatus.isEnabled {
                        HelperSetupView(store: store)
                    }

                    if #available(macOS 26.0, *) {
                        GlassEffectContainer(spacing: 14) {
                            CurrentConfigurationView(store: store)
                                .glassEffect(
                                    .regular,
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                                )

                            AllocationControlView(store: store)
                                .glassEffect(
                                    .regular.interactive(),
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                                )
                        }
                    } else {
                        CurrentConfigurationView(store: store)
                        AllocationControlView(store: store)
                    }

                    safetyNote

                    if let notice = store.notice {
                        noticeView(notice)
                    }
                }
                .padding(16)
            }

            Divider()
            footer
        }
        .frame(width: 390, height: 590)
        .task {
            await store.loadIfNeeded()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "memorychip")
                .font(.system(size: 28))
                .symbolRenderingMode(.hierarchical)

            VStack(alignment: .leading, spacing: 2) {
                Text("Silicon VRAM")
                    .font(.title2.weight(.semibold))

                if let configuredLimitMB = store.snapshot?.configuredLimitMB {
                    Text(
                        configuredLimitMB == 0
                            ? "Using the macOS default"
                            : "\(MemoryFormatting.gibibytes(fromMB: configuredLimitMB)) kernel ceiling"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                Task {
                    await store.refresh()
                }
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .help("Refresh Status")
            .disabled(store.isBusy)
        }
    }

    private var footer: some View {
        HStack {
            SettingsLink {
                Label("Settings", systemImage: "gearshape")
            }
            .buttonStyle(.plain)

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("q")
        }
        .font(.caption)
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private var safetyNote: some View {
        Label {
            Text(
                "The configured value is a ceiling, not memory reserved immediately. Apps showing 11.84 GB may be displaying a cached default or a different metric."
            )
        } icon: {
            Image(systemName: "info.circle")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }

    private func noticeView(_ notice: OperationNotice) -> some View {
        let color: Color = notice.kind == .error ? .red : .secondary
        let icon: String
        switch notice.kind {
        case .information:
            icon = "info.circle.fill"
        case .success:
            icon = "checkmark.circle.fill"
        case .error:
            icon = "exclamationmark.triangle.fill"
        }

        return Label(notice.message, systemImage: icon)
            .font(.caption)
            .foregroundStyle(color)
            .textSelection(.enabled)
    }
}
