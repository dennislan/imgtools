import SwiftUI
import AppKit

/// File row showing thumbnail, name, size, and processing status.
struct FileRowView: View {
    let image: ImageFile
    let viewModel: ContentViewModel

    @State private var isHovered = false

    var body: some View {
        HStack(spacing: 10) {
            // Thumbnail
            thumbView
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
                )

            // File info
            VStack(alignment: .leading, spacing: 2) {
                Text(image.fileName)
                    .font(.body)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(image.fileExtension.uppercased())
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.15), in: Capsule())
                    Text(FileSizeFormatter.format(image.fileSize))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Status indicator
            statusIcon

            // Delete button (hover only)
            if isHovered {
                deleteButton
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isHovered ? Color.secondary.opacity(0.08) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
        .onHover { hovered in
            isHovered = hovered
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var thumbView: some View {
        if let thumb = image.thumbnail {
            Image(nsImage: thumb)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 44, height: 44)
                .clipped()
        } else {
            Image(systemName: "photo")
                .foregroundStyle(.secondary)
                .frame(width: 44, height: 44)
        }
    }

    private var statusIcon: some View {
        Group {
            switch viewModel.status(for: image) {
            case .idle:
                Circle()
                    .fill(Color.secondary.opacity(0.25))
            case .processing:
                ProgressView()
                    .scaleEffect(0.7)
            case .success:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .failure(let error):
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .help(error)
            }
        }
        .frame(width: 16, height: 16)
    }

    private var deleteButton: some View {
        let color: Color = isHovered ? .secondary : Color.secondary.opacity(0.3)
        return Button(action: { viewModel.remove(image) }) {
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(color)
        }
        .buttonStyle(.plain)
        .frame(width: 20, height: 20)
    }
}
