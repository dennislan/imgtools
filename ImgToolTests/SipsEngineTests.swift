import XCTest
import AppKit
@testable import ImgTool

final class SipsEngineTests: XCTestCase {

    var engine: SipsEngine!

    override func setUp() async throws {
        try await super.setUp()
        engine = SipsEngine.shared
    }

    // MARK: - buildArguments

    func testBuildArgumentsFormatOnly() async {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .none
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.jpg")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["-s", "format", "jpg", "--out", "/tmp/test_processed.jpg", "/tmp/test.png"])
    }

    func testBuildArgumentsWithQuality() async {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .quality,
            quality: .high
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.jpg")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["-s", "format", "jpg", "-s", "formatOptions", "high", "--out", "/tmp/test_processed.jpg", "/tmp/test.png"])
    }

    func testBuildArgumentsWithResampleWidth() async {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .resolution,
            resampleWidth: 800,
            resampleHeight: nil
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.jpg")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["--resampleWidth", "800", "-s", "format", "jpg", "-s", "formatOptions", "best", "--out", "/tmp/test_processed.jpg", "/tmp/test.png"])
    }

    func testBuildArgumentsWithResampleHeight() async {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .png,
            compressionMode: .resolution,
            resampleWidth: nil,
            resampleHeight: 600
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.png")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["--resampleHeight", "600", "-s", "format", "png", "--out", "/tmp/test_processed.png", "/tmp/test.png"])
    }

    func testBuildArgumentsPNGNoQuality() async {
        let url = URL(fileURLWithPath: "/tmp/test.jpg")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .png,
            compressionMode: .quality,
            quality: .best
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.png")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["-s", "format", "png", "--out", "/tmp/test_processed.png", "/tmp/test.jpg"])
    }

    func testBuildArgumentsTIFFWithQuality() async {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let image = ImageFile(url: url)
        let config = ImageFile.ProcessConfig(
            targetFormat: .tif,
            compressionMode: .quality,
            quality: .low
        )
        let outputURL = URL(fileURLWithPath: "/tmp/test_processed.tif")

        let args = await engine.buildArguments(image: image, config: config, outputURL: outputURL)

        XCTAssertEqual(args, ["-s", "format", "tif", "-s", "formatOptions", "low", "--out", "/tmp/test_processed.tif", "/tmp/test.png"])
    }

    // MARK: - estimateQuality

    func testEstimateQualityBest() {
        let result = SipsEngine.estimateQuality(from: 1_000_000, targetKB: 600)
        XCTAssertEqual(result, .best)
    }

    func testEstimateQualityHigh() {
        let result = SipsEngine.estimateQuality(from: 1_000_000, targetKB: 300)
        XCTAssertEqual(result, .high)
    }

    func testEstimateQualityMed() {
        let result = SipsEngine.estimateQuality(from: 1_000_000, targetKB: 150)
        XCTAssertEqual(result, .med)
    }

    func testEstimateQualityLow() {
        let result = SipsEngine.estimateQuality(from: 1_000_000, targetKB: 50)
        XCTAssertEqual(result, .low)
    }

    func testEstimateQualityExactBoundaryBest() {
        let result = SipsEngine.estimateQuality(from: 1024, targetKB: 0.5)
        XCTAssertEqual(result, .best)
    }

    // MARK: - isAvailable

    func testSipsIsAvailable() async {
        let available = await engine.isAvailable
        XCTAssertTrue(available, "/usr/bin/sips should exist on macOS")
    }

    // MARK: - Live sips execution

    func testProcessImagePNGToJPEG() async throws {
        let inputURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: inputURL) }

        let image = ImageFile(url: inputURL)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .quality,
            quality: .high
        )

        let result = try await engine.processImage(image, config: config)

        XCTAssertTrue(result.success, "Processing should succeed")
        XCTAssertNotNil(result.outputURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: result.outputURL!.path))
        XCTAssertNotNil(result.processedSize)
        XCTAssertGreaterThan(result.processedSize!, 0)

        if let outputURL = result.outputURL {
            try? FileManager.default.removeItem(at: outputURL)
        }
    }

    func testProcessImagePNGToTIFF() async throws {
        let inputURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: inputURL) }

        let image = ImageFile(url: inputURL)
        let config = ImageFile.ProcessConfig(
            targetFormat: .tif,
            compressionMode: .quality,
            quality: .med
        )

        let result = try await engine.processImage(image, config: config)

        XCTAssertTrue(result.success)
        XCTAssertNotNil(result.outputURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: result.outputURL!.path))

        if let outputURL = result.outputURL {
            try? FileManager.default.removeItem(at: outputURL)
        }
    }

    func testProcessImagePNGToPNG() async throws {
        let inputURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: inputURL) }

        let image = ImageFile(url: inputURL)
        let config = ImageFile.ProcessConfig(
            targetFormat: .png,
            compressionMode: .none
        )

        let result = try await engine.processImage(image, config: config)

        XCTAssertTrue(result.success)
        XCTAssertNotNil(result.outputURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: result.outputURL!.path))

        if let outputURL = result.outputURL {
            try? FileManager.default.removeItem(at: outputURL)
        }
    }

    func testProcessImageResampleWidth() async throws {
        let inputURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: inputURL) }

        let image = ImageFile(url: inputURL)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .resolution,
            resampleWidth: 50
        )

        let result = try await engine.processImage(image, config: config)

        XCTAssertTrue(result.success)
        XCTAssertNotNil(result.outputURL)

        if let outputURL = result.outputURL {
            try? FileManager.default.removeItem(at: outputURL)
        }
    }

    func testProcessImageNonExistentFileThrows() async {
        let fakeURL = URL(fileURLWithPath: "/tmp/nonexistent_file_12345.png")
        let image = ImageFile(url: fakeURL)
        let config = ImageFile.ProcessConfig(
            targetFormat: .jpeg,
            compressionMode: .none
        )

        do {
            _ = try await engine.processImage(image, config: config)
            XCTFail("Should throw for non-existent file")
        } catch let error as SipsError {
            if case .inputNotFound = error {
            } else {
                XCTFail("Expected inputNotFound error, got \(error)")
            }
        } catch {
            XCTFail("Unexpected error type: \(error)")
        }
    }

    func testRunSipsDirectly() async throws {
        let inputURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: inputURL) }

        let outputURL = inputURL.deletingLastPathComponent()
            .appendingPathComponent("test_direct_processed.jpg")

        let args = ["-s", "format", "jpg", "-s", "formatOptions", "high", "--out", outputURL.path, inputURL.path]

        let output = try await SipsEngine.runSips(sipsPath: "/usr/bin/sips", arguments: args)

        XCTAssertEqual(output.terminationStatus, 0, "sips should exit with 0")
        XCTAssertTrue(FileManager.default.fileExists(atPath: outputURL.path))

        try? FileManager.default.removeItem(at: outputURL)
    }

    // MARK: - Helpers

    private func createTestPNG() throws -> URL {
        let size = NSSize(width: 100, height: 100)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.red.setFill()
        NSRect(x: 0, y: 0, width: 100, height: 100).fill()
        image.unlockFocus()

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "TestError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG data"])
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("imgtool_test_\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }
}
