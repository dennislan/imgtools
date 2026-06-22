import SwiftUI
import AppKit

/// ViewModel for the main content view. Manages file list, config, and processing.
@MainActor
final class ContentViewModel: ObservableObject {
    @Published var images: [ImageFile] = []
    @Published var results: [UUID: ProcessingResult] = [:]

    // Config
    @Published var targetFormat: ImageFormat = .jpeg
    @Published var compressionMode: ImageFile.CompressionMode = .quality
    @Published var quality: ImageFile.CompressionQuality = .best
    @Published var targetSizeKB: Double = 500
    @Published var resampleWidth: Int?
    @Published var resampleHeight: Int?

    @Published var isProcessing = false
    @Published var overallProgress: Double = 0

    // MARK: - File Management

    func addFiles(_ urls: [URL]) {
        let newImages = urls.compactMap { url -> ImageFile? in
            let path = url.path
            guard FileManager.default.fileExists(atPath: path) else {
                return nil
            }
            var img = ImageFile(url: url)
            if let nsImage = NSImage(contentsOf: url) {
                img.thumbnail = nsImage
            } else {
                img.thumbnail = NSImage(systemSymbolName: "photo", accessibilityDescription: "图片")
            }
            return img
        }
        images.append(contentsOf: newImages)
    }

    func remove(_ image: ImageFile) {
        images.removeAll { $0.id == image.id }
        results.removeValue(forKey: image.id)
    }

    func clearAll() {
        images.removeAll()
        results.removeAll()
        overallProgress = 0
    }

    // MARK: - Processing

    func processAll() {
        guard !images.isEmpty, !isProcessing else {
            return
        }

        isProcessing = true
        overallProgress = 0

        Task {
            let totalCount = Double(images.count)
            var processedCount = 0.0

            for image in images {
                let config = buildConfig(for: image)

                do {
                    let result = try await HAVLICEngine.shared.processImage(image, config: config)
                    self.results[image.id] = result
                } catch {
                    self.results[image.id] = ProcessingResult(
                        inputURL: image.url,
                        outputURL: nil,
                        originalSize: image.fileSize,
                        processedSize: nil,
                        success: false,
                        error: error.localizedDescription,
                        startTime: Date(),
                        endTime: Date()
                    )
                }
                processedCount += 1
                self.overallProgress = processedCount / totalCount
            }

            self.isProcessing = false
        }
    }

    /// Build the ProcessConfig for a single image based on current settings.
    private func buildConfig(for image: ImageFile) -> ImageFile.ProcessConfig {
        var config: ImageFile.ProcessConfig

        switch compressionMode {
        case .none:
            config = ImageFile.ProcessConfig(
                targetFormat: targetFormat,
                compressionMode: .none
            )

        case .quality:
            config = ImageFile.ProcessConfig(
                targetFormat: targetFormat,
                compressionMode: .quality,
                quality: quality
            )

        case .targetSize:
            // Estimate quality from target size ratio
            let estimatedQuality = HAVLICEngine.estimateQuality(
                from: image.fileSize,
                targetKB: targetSizeKB
            )
            config = ImageFile.ProcessConfig(
                targetFormat: targetFormat,
                compressionMode: .targetSize,
                quality: estimatedQuality
            )

        case .resolution:
            config = ImageFile.ProcessConfig(
                targetFormat: targetFormat,
                compressionMode: .resolution,
                resampleWidth: resampleWidth,
                resampleHeight: resampleHeight
            )
        }

        return config
    }

    // MARK: - Status

    enum Status {
        case idle, processing, success, failure(String)
    }

    func status(for image: ImageFile) -> Status {
        guard let result = results[image.id] else { return .idle }
        if result.success {
            return .success
        } else {
            return .failure(result.error ?? "未知错误")
        }
    }
}
