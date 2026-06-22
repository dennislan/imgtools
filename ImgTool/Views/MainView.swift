import SwiftUI
import UniformTypeIdentifiers

/// Main app view — split layout with file list on left, config on right.
struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
                .padding(.vertical, 12)
                .padding(.horizontal, 24)
                .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Main content area
            if viewModel.images.isEmpty {
                // Empty state with drop zone
                VStack(spacing: 16) {
                    dropZoneContent
                        .frame(maxWidth: 400)
                        .padding(.top, 80)

                    Text("支持 PNG、JPEG、TIFF、GIF、BMP、PDF、HEIC 等格式")
                        .font(.caption)
                        .foregroundStyle(.secondary.opacity(0.7))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Split: left = file list, right = config
                VStack(spacing: 0) {
                    HSplitView {
                        fileListSection
                            .frame(minWidth: 320)
                        configSection
                            .frame(minWidth: 280)
                    }

                    // Progress bar + results summary
                    if !viewModel.results.isEmpty {
                        Divider()
                        VStack(spacing: 0) {
                            ProgressBarView(
                                progress: viewModel.overallProgress,
                                isProcessing: viewModel.isProcessing
                            )
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)

                            if !viewModel.isProcessing {
                                ResultSummaryView(results: Array(viewModel.results.values))
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 12)
                            }
                        }
                    }
                }
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .toolbar { toolbarItems }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Label("ImgTool", systemImage: "photo.on.rectangle.angled")
                .font(.headline)
                .foregroundStyle(.primary)

            Spacer()

            if !viewModel.images.isEmpty {
                Text("\(viewModel.images.count) 张文件")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.15), in: Capsule())
            }

            Button(action: { viewModel.clearAll() }) {
                Label("清空", systemImage: "trash")
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .disabled(viewModel.isProcessing)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Drop Zone Content

    private var dropZoneContent: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("拖放图片到这里开始")
                .font(.title2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(32)
        .background(Color.secondary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.accentColor.opacity(0.3), lineWidth: 1.5)
        )
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers)
        }
    }

    // MARK: - File List

    private var fileListSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("文件列表")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                Spacer()

                Button(action: openFilePanel) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
            }
            .background(Color.secondary.opacity(0.05))

            Divider()

            ScrollView {
                VStack(spacing: 4) {
                    ForEach(viewModel.images) { image in
                        FileRowView(image: image, viewModel: viewModel)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers)
        }
    }

    // MARK: - Config Panel

    private var configSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("处理设置")
                .font(.subheadline)
                .fontWeight(.semibold)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)

            ScrollView {
                VStack(spacing: 16) {
                    // Format selector
                    Picker("输出格式", selection: $viewModel.targetFormat) {
                        ForEach(ImageFormat.allCases) { format in
                            Text(format.displayName).tag(format)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 16)

                    // Compression mode
                    Picker("压缩模式", selection: $viewModel.compressionMode) {
                        ForEach(ImageFile.CompressionMode.allCases) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 16)

                    // Quality selector
                    if viewModel.compressionMode == .quality {
                        qualityPicker
                            .padding(.horizontal, 16)
                    }

                    // Target size input
                    if viewModel.compressionMode == .targetSize {
                        targetSizeInput
                            .padding(.horizontal, 16)
                    }

                    // Resolution input
                    if viewModel.compressionMode == .resolution {
                        resolutionInput
                            .padding(.horizontal, 16)
                    }

                    Spacer()

                    // Process button
                    processButton
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                }
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var qualityPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("质量等级")
                .font(.caption)
                .foregroundStyle(.secondary)
            Picker("", selection: $viewModel.quality) {
                ForEach([ImageFile.CompressionQuality.low, .med, .high, .best], id: \.self) { q in
                    Text(q.displayName).tag(q)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var targetSizeInput: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("目标大小 (KB)")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                TextField("例如 500", value: $viewModel.targetSizeKB, formatter: NumberFormatter())
                    .textFieldStyle(.roundedBorder)
                Text("KB")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var resolutionInput: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("目标分辨率")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("宽")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    TextField("800", value: $viewModel.resampleWidth, formatter: intFormatter)
                        .textFieldStyle(.roundedBorder)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("高")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    TextField("600", value: $viewModel.resampleHeight, formatter: intFormatter)
                        .textFieldStyle(.roundedBorder)
                }
            }
        }
    }

    private var processButton: some View {
        Button(action: viewModel.processAll) {
            HStack {
                if viewModel.isProcessing {
                    ProgressView()
                        .scaleEffect(0.8)
                }
                Text(viewModel.isProcessing ? "处理中..." : "开始处理")
            }
            .frame(maxWidth: .infinity)
            .font(.headline)
        }
        .buttonStyle(.borderedProminent)
        .tint(viewModel.isProcessing ? .orange : .accentColor)
        .disabled(viewModel.images.isEmpty || viewModel.isProcessing)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .automatic) {
            Button(action: openFilePanel) {
                Image(systemName: "folder")
            }
            .help("从文件夹选择")
        }
    }

    private func openFilePanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [
            .png, .jpeg, .tiff, .gif, .bmp, .pdf, .heic, .heif
        ]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        if panel.runModal() == .OK {
            viewModel.addFiles(panel.urls)
        }
    }

    // MARK: - Helpers

    private var intFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.allowsFloats = false
        return formatter
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        let validProviders = providers.filter {
            $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
        }

        Task { @MainActor in
            var urls: [URL] = []
            for provider in validProviders {
                if let url = await loadFileURL(from: provider) {
                    urls.append(url)
                }
            }
            if !urls.isEmpty {
                viewModel.addFiles(urls)
            }
        }

        return !validProviders.isEmpty
    }

    private func loadFileURL(from provider: NSItemProvider) async -> URL? {
        await withCheckedContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { data, _ in
                if let url = data as? URL {
                    continuation.resume(returning: url)
                } else if let nsURL = data as? NSURL {
                    continuation.resume(returning: nsURL as URL)
                } else if let data = data as? Data,
                          let nsURL = NSURL(dataRepresentation: data, relativeTo: nil) as URL? {
                    continuation.resume(returning: nsURL)
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
