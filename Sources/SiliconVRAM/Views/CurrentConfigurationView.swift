import SwiftUI

struct CurrentConfigurationView: View {
    @ObservedObject var store: MemoryAllocationStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let snapshot = store.snapshot {
                Text("Current Configuration")
                    .font(.headline)

                MetricRow(
                    title: "Kernel ceiling",
                    value: configuredLimitText(snapshot),
                    systemImage: "gauge.with.dots.needle.67percent"
                )

                MetricRow(
                    title: "Metal recommendation",
                    value: recommendedLimitText(snapshot),
                    systemImage: "sparkles"
                )

                MetricRow(
                    title: "Unified memory",
                    value: MemoryFormatting.gibibytes(fromMB: snapshot.totalMemoryMB),
                    systemImage: "cpu"
                )
            } else {
                HStack {
                    ProgressView()
                    Text("Reading unified-memory configuration...")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 72)
            }
        }
        .padding(16)
        .background {
            if #unavailable(macOS 26.0) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.regularMaterial)
            }
        }
    }

    private func configuredLimitText(_ snapshot: MemorySnapshot) -> String {
        guard let configuredLimitMB = snapshot.configuredLimitMB else {
            return "Unavailable"
        }
        return configuredLimitMB == 0
            ? "System Default"
            : MemoryFormatting.gibibytes(fromMB: configuredLimitMB, fractionDigits: 1)
    }

    private func recommendedLimitText(_ snapshot: MemorySnapshot) -> String {
        guard let recommendedWorkingSetMB = snapshot.recommendedWorkingSetMB else {
            return "Unavailable"
        }
        return MemoryFormatting.gibibytes(fromMB: recommendedWorkingSetMB, fractionDigits: 1)
    }
}

private struct MetricRow: View {
    let title: String
    let value: String
    let systemImage: String

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .fontWeight(.semibold)
                .monospacedDigit()
                .lineLimit(1)
        }
        .font(.subheadline)
    }
}
