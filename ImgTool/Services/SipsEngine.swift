import Foundation

/// Output captured from a sips process execution.
struct SipsProcessOutput {
    let terminationStatus: Int32
    let stdout: String
    let stderr: String
}

@MainActor
final class SipsEngine {
    static let shared = SipsEngine()
    let sipsPath = "/usr/bin/sips"

    private init() {}

    var isAvailable: Bool {
        FileManager.default.fileExists(atPath: sipsPath)
    }

    func processImage(_ image: ImageFile, config: ImageFile.ProcessConfig) async throws -> ProcessingResult {
        let startTime = Date()
        let outputURL = image.url.deletingLastPathComponent()
            .appendingPathComponent("\(image.fileNameWithoutExtension)_processed.\(config.targetFormat.rawValue)")

        guard FileManager.default.fileExists(atPath: image.url.path) else {
            throw SipsError.inputNotFound(image.url)
        }

        let args = buildArguments(image: image, config: config, outputURL: outputURL)
        let originalSize = image.fileSize

        let output: SipsProcessOutput = try await Self.runSips(sipsPath: "/usr/bin/sips", arguments: args)

        guard output.terminationStatus == 0 else {
            let errorMsg = output.stderr.isEmpty ? "sips 执行失败 (code \(output.terminationStatus))" : output.stderr
            throw SipsError.commandFailed(errorMsg)
        }

        let processedSize: Int64?
        if FileManager.default.fileExists(atPath: outputURL.path),
           let attrs = try? FileManager.default.attributesOfItem(atPath: outputURL.path),
           let size = attrs[.size] as? Int {
            processedSize = Int64(size)
        } else {
            processedSize = nil
        }

        let endTime = Date()
        return ProcessingResult(
            inputURL: image.url,
            outputURL: outputURL,
            originalSize: originalSize,
            processedSize: processedSize,
            success: true,
            error: nil,
            startTime: startTime,
            endTime: endTime
        )
    }

    static func runSips(sipsPath: String, arguments: [String]) async throws -> SipsProcessOutput {
        try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: sipsPath)
            process.arguments = arguments
            process.currentDirectoryURL = URL(fileURLWithPath: "/tmp")

            let outputPipe = Pipe()
            let errorPipe = Pipe()
            process.standardOutput = outputPipe
            process.standardError = errorPipe

            try process.run()

            let stdoutData = outputPipe.fileHandleForReading.readDataToEndOfFile()
            let stderrData = errorPipe.fileHandleForReading.readDataToEndOfFile()

            process.waitUntilExit()

            let stdout = String(decoding: stdoutData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            let stderr = String(decoding: stderrData, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)

            return SipsProcessOutput(
                terminationStatus: process.terminationStatus,
                stdout: stdout,
                stderr: stderr
            )
        }.value
    }

    func buildArguments(image: ImageFile, config: ImageFile.ProcessConfig, outputURL: URL) -> [String] {
        var args: [String] = []

        if let width = config.resampleWidth {
            args += ["--resampleWidth", "\(width)"]
        } else if let height = config.resampleHeight {
            args += ["--resampleHeight", "\(height)"]
        }

        args += ["-s", "format", config.targetFormat.sipsName]

        if config.targetFormat.supportsQuality, let quality = config.quality {
            args += ["-s", "formatOptions", quality.rawValue]
        }

        args += ["--out", outputURL.path]
        args.append(image.url.path)

        return args
    }

    nonisolated static func estimateQuality(from originalBytes: Int64, targetKB: Double) -> ImageFile.CompressionQuality {
        let targetBytes = Int64(targetKB * 1024)
        let ratio = Double(targetBytes) / Double(originalBytes)

        if ratio > 0.5 {
            return .best
        } else if ratio > 0.2 {
            return .high
        } else if ratio > 0.1 {
            return .med
        } else {
            return .low
        }
    }
}

enum SipsError: LocalizedError {
    case inputNotFound(URL)
    case commandFailed(String)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .inputNotFound(let url):
            return "找不到文件: \(url.lastPathComponent)"
        case .commandFailed(let msg):
            return "处理失败: \(msg)"
        case .unknown(let msg):
            return "未知错误: \(msg)"
        }
    }
}
