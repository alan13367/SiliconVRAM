import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: MemoryAllocationStore

    var body: some View {
        Form {
            Section("Privileged Helper") {
                LabeledContent("Status", value: store.helperStatus.title)

                Text(store.helperStatus.detail)
                    .foregroundStyle(.secondary)

                HStack {
                    Button("Install or Update Helper") {
                        store.installHelper()
                    }

                    Button("Open Login Items") {
                        store.openHelperSettings()
                    }
                }
            }

            Section("About the Number") {
                Text(
                    "The kernel ceiling is read directly from iogpu.wired_limit_mb. Metal's recommendation is a separate performance estimate, and third-party tools may cache the default value."
                )
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .task {
            await store.loadIfNeeded()
        }
    }
}
