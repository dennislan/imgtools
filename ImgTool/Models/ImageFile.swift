import Foundation
import AppKit
import UniformTypeIdentifiers

/// Supported image formats via sips.
enum ImageFormat: String, CaseIterable, Identifiable, Codable {
    case png
    case jpeg = "jpg"
    case tif
    case gif
    case bmp
    case pdf
    case exr
    case jp2

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .png: return "PNG"
        case .jpeg: return "JPEG"
        case .tif: return "TIFF"
        case .gif: return "GIF"
        case .bmp: return "BMP"
        case .pdf: return "PDF"
        case .exr: return "OpenEXR"
        case .jp2: return "JPEG 2000"
        }
    }

    /// Formats that accept quality/formatOptions.
    var supportsQuality: Bool {
        self == .jpeg || self == .tif
    }

    /// Format name expected by `sips` command-line tool.
    var sipsName: String {
        switch self {
        case .png: return "png"
        case .jpeg: return "jpeg"
        case .tif: return "tiff"
        case .gif: return "gif"
        case .bmp: return "bmp"
        case .pdf: return "pdf"
        case .exr: return "exr"
        case .jp2: return "jp2"
        }
    }
}

/// Input image info extracted from file system.
struct ImageFile: Identifiable, Equatable {
    let id: UUID
    let url: URL
    let fileName: String
    let fileSize: Int64
    var thumbnail: NSImage?
    var fileExtension: String { url.pathExtension.lowercased() }

    var fileNameWithoutExtension: String {
        NSString(string: fileName).deletingPathExtension
    }

    /// Format detected from file extension.
    var detectedFormat: ImageFormat? {
        ImageFormat.allCases.first { $0.rawValue == fileExtension }
    }

    /// Whether sips can read this format.
    var isSupportedInput: Bool {
        let supportedExtensions = [
            "png", "jpg", "jpeg", "tif", "tiff", "gif", "bmp",
            "psd", "pdf", "heic", "heif", "raw", "exr", "jp2"
        ]
        return supportedExtensions.contains(fileExtension)
    }

    // MARK: - Nested Enums

    /// Quality level for JPEG/TIFF compression.
    enum CompressionQuality: String, CaseIterable, Identifiable, Codable {
        case low = "low"
        case med = "med"
        case high = "high"
        case best = "best"

        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .low: return "低"
            case .med: return "中"
            case .high: return "高"
            case .best: return "最佳"
            }
        }
    }

    /// Compression mode selector.
    enum CompressionMode: String, CaseIterable, Identifiable, Codable {
        case none
        case quality
        case targetSize
        case resolution

        var id: String { rawValue }
        var displayName: String {
            switch self {
            case .none: return "仅转换格式"
            case .quality: return "质量等级"
            case .targetSize: return "目标大小"
            case .resolution: return "分辨率缩放"
            }
        }
    }

    /// Configuration for a single image's processing.
    struct ProcessConfig {
        let targetFormat: ImageFormat
        let compressionMode: CompressionMode
        let quality: CompressionQuality?
        let targetSizeKB: Double?
        let resampleWidth: Int?
        let resampleHeight: Int?

        init(targetFormat: ImageFormat,
             compressionMode: CompressionMode = .none,
             quality: CompressionQuality? = .best,
             targetSizeKB: Double? = nil,
             resampleWidth: Int? = nil,
             resampleHeight: Int? = nil) {
            self.targetFormat = targetFormat
            self.compressionMode = compressionMode
            self.quality = quality
            self.targetSizeKB = targetSizeKB
            self.resampleWidth = resampleWidth
            self.resampleHeight = resampleHeight
        }
    }

    // MARK: - Init

    init(id: UUID = UUID(), url: URL) {
        self.id = id
        self.url = url
        self.fileName = url.lastPathComponent
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
            self.fileSize = Int64(size)
        } else if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
                  let size = attrs[.size] as? Int {
            self.fileSize = Int64(size)
        } else {
            self.fileSize = 0
        }
    }

    // MARK: - Equatable

    static func == (lhs: ImageFile, rhs: ImageFile) -> Bool {
        lhs.id == rhs.id && lhs.url == rhs.url
    }
}

/// Result of processing a single image.
struct ProcessingResult {
    let inputURL: URL
    let outputURL: URL?
    let originalSize: Int64
    let processedSize: Int64?
    let success: Bool
    let error: String?
    let startTime: Date
    let endTime: Date?
}
