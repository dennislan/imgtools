import SwiftUI

/// Summary of processing results for all images.
struct ResultSummaryView: View {
    let results: [ProcessingResult]

    var totalCount: Int { results.count }
    var successCount: Int { results.filter(\.success).count }
    var failCount: Int { results.filter { !$0.success }.count }

    var totalOriginalSize: Int64 {
        results.reduce(0) { $0 + $1.originalSize }
    }

    var totalProcessedSize: Int64 {
        results.compactMap(\.processedSize).reduce(0, +)
    }

    var savingsPercent: Double {
        guard totalOriginalSize > 0, totalProcessedSize < totalOriginalSize else { return 0 }
        return (1.0 - Double(totalProcessedSize) / Double(totalOriginalSize)) * 100
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Summary header
            HStack(spacing: 16) {
                Label("\(successCount)/\(totalCount)", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(successCount == totalCount ? .green : .primary)

                Spacer()

                if successCount > 0 && failCount == 0 {
                    // All success — show savings
                    savingsBadge
                }
            }

            // Per-file results
            if !results.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(results, id: \.inputURL) { result in
                        ResultRowView(result: result)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }

    private var savingsBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "arrow.down.circle.fill")
                .foregroundStyle(.green)
            Text("节省 \(String(format: "%.0f", savingsPercent))%")
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.green)
        }
    }
}

struct ResultRowView: View {
    let result: ProcessingResult

    var body: some View {
        HStack(spacing: 8) {
            // Status icon
            Image(systemName: result.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(result.success ? .green : .red)

            // File name
            Text(result.inputURL.lastPathComponent)
                .font(.subheadline)
                .lineLimit(1)

            Spacer()

            // Size change
            if result.success {
                HStack(spacing: 4) {
                    Text(FileSizeFormatter.format(result.originalSize))
                        .foregroundStyle(.secondary)

                    Text("→")
                        .foregroundStyle(.secondary.opacity(0.5))

                    Text(FileSizeFormatter.format(result.processedSize ?? 0))
                        .fontWeight(.medium)

                    if let processed = result.processedSize, processed < result.originalSize {
                        Text("(-\(String(format: "%.0f", (1.0 - Double(processed) / Double(result.originalSize)) * 100))%)")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                }
            } else {
                HStack(spacing: 4) {
                    Text("失败")
                        .foregroundStyle(.red)
                        .font(.caption)
                    if let error = result.error, !error.isEmpty {
                        CopyableText(content: error)
                            .foregroundStyle(.red.opacity(0.8))
                            .font(.caption2)
                            .lineLimit(2)
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// A text view that copies its content to the pasteboard on double-click.
struct CopyableText: View {
    let content: String

    var body: some View {
        Text(content)
            .onTapGesture(count: 2) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(content, forType: .string)
            }
            .help("双击复制")
    }
}
