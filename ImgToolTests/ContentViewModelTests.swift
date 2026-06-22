import XCTest
import AppKit
@testable import ImgTool

final class ContentViewModelTests: XCTestCase {

    var viewModel: ContentViewModel!

    override func setUp() async throws {
        try await super.setUp()
        await MainActor.run {
            viewModel = ContentViewModel()
        }
    }

    override func tearDown() async throws {
        viewModel = nil
        try await super.tearDown()
    }

    // MARK: - addFiles

    func testAddFilesWithValidImage() async throws {
        let testURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: testURL) }

        await viewModel.addFiles([testURL])

        let images = await viewModel.images
        XCTAssertEqual(images.count, 1)
        XCTAssertEqual(images[0].fileName, testURL.lastPathComponent)
        XCTAssertGreaterThan(images[0].fileSize, 0)
    }

    func testAddFilesWithNonExistentFile() async {
        let fakeURL = URL(fileURLWithPath: "/tmp/nonexistent_\(UUID().uuidString).png")

        await viewModel.addFiles([fakeURL])

        let images = await viewModel.images
        XCTAssertEqual(images.count, 0, "Non-existent files should be filtered out")
    }

    func testAddMultipleFiles() async throws {
        let testURL1 = try createTestPNG()
        let testURL2 = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL1)
            try? FileManager.default.removeItem(at: testURL2)
        }

        await viewModel.addFiles([testURL1, testURL2])

        let images = await viewModel.images
        XCTAssertEqual(images.count, 2)
    }

    func testAddFilesAppendsNotReplaces() async throws {
        let testURL1 = try createTestPNG()
        let testURL2 = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL1)
            try? FileManager.default.removeItem(at: testURL2)
        }

        await viewModel.addFiles([testURL1])
        await viewModel.addFiles([testURL2])

        let images = await viewModel.images
        XCTAssertEqual(images.count, 2)
    }

    // MARK: - remove

    func testRemoveImage() async throws {
        let testURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: testURL) }

        await viewModel.addFiles([testURL])
        let images = await viewModel.images
        XCTAssertEqual(images.count, 1)

        await viewModel.remove(images[0])
        let afterRemove = await viewModel.images
        XCTAssertEqual(afterRemove.count, 0)
    }

    // MARK: - clearAll

    func testClearAll() async throws {
        let testURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: testURL) }

        await viewModel.addFiles([testURL])
        await viewModel.clearAll()

        let images = await viewModel.images
        let results = await viewModel.results
        let progress = await viewModel.overallProgress

        XCTAssertEqual(images.count, 0)
        XCTAssertEqual(results.count, 0)
        XCTAssertEqual(progress, 0)
    }

    // MARK: - processAll

    func testProcessAllSuccess() async throws {
        let testURL = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL)
            let outputURL = testURL.deletingLastPathComponent()
                .appendingPathComponent("test_processed.jpg")
            try? FileManager.default.removeItem(at: outputURL)
        }

        await viewModel.addFiles([testURL])

        await viewModel.setTargetFormat(.jpeg)
        await viewModel.setCompressionMode(.quality)
        await viewModel.setQuality(.high)

        await viewModel.processAll()

        let results = await viewModel.results
        let isProcessing = await viewModel.isProcessing

        XCTAssertEqual(results.count, 1)
        XCTAssertFalse(isProcessing)
        XCTAssertTrue(results.values.first!.success)
        XCTAssertNotNil(results.values.first!.outputURL)

        if let outputURL = results.values.first!.outputURL {
            XCTAssertTrue(FileManager.default.fileExists(atPath: outputURL.path))
        }
    }

    func testProcessAllWithTIFFOutput() async throws {
        let testURL = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL)
            let outputURL = testURL.deletingLastPathComponent()
                .appendingPathComponent("test_processed.tif")
            try? FileManager.default.removeItem(at: outputURL)
        }

        await viewModel.addFiles([testURL])
        await viewModel.setTargetFormat(.tif)
        await viewModel.setCompressionMode(.quality)
        await viewModel.setQuality(.med)

        await viewModel.processAll()

        let results = await viewModel.results
        XCTAssertTrue(results.values.first!.success)
    }

    func testProcessAllWithResolutionMode() async throws {
        let testURL = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL)
            let outputURL = testURL.deletingLastPathComponent()
                .appendingPathComponent("test_processed.jpg")
            try? FileManager.default.removeItem(at: outputURL)
        }

        await viewModel.addFiles([testURL])
        await viewModel.setTargetFormat(.jpeg)
        await viewModel.setCompressionMode(.resolution)
        await viewModel.setResampleWidth(50)

        await viewModel.processAll()

        let results = await viewModel.results
        XCTAssertTrue(results.values.first!.success)
    }

    func testProcessAllWithTargetSizeMode() async throws {
        let testURL = try createTestPNG()
        defer {
            try? FileManager.default.removeItem(at: testURL)
            let outputURL = testURL.deletingLastPathComponent()
                .appendingPathComponent("test_processed.jpg")
            try? FileManager.default.removeItem(at: outputURL)
        }

        await viewModel.addFiles([testURL])
        await viewModel.setTargetFormat(.jpeg)
        await viewModel.setCompressionMode(.targetSize)
        await viewModel.setTargetSizeKB(50)

        await viewModel.processAll()

        let results = await viewModel.results
        XCTAssertTrue(results.values.first!.success)
    }

    func testProcessAllEmptyDoesNothing() async {
        await viewModel.processAll()

        let isProcessing = await viewModel.isProcessing
        XCTAssertFalse(isProcessing)
    }

    // MARK: - status

    func testStatusIdleBeforeProcessing() async throws {
        let testURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: testURL) }

        await viewModel.addFiles([testURL])
        let images = await viewModel.images

        let status = await viewModel.status(for: images[0])
        if case .idle = status {
        } else {
            XCTFail("Expected idle status, got \(status)")
        }
    }

    // MARK: - Helpers

    private func createTestPNG() throws -> URL {
        let size = NSSize(width: 100, height: 100)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.blue.setFill()
        NSRect(x: 0, y: 0, width: 100, height: 100).fill()
        image.unlockFocus()

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "TestError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG data"])
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("imgtool_vm_test_\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }
}

extension ContentViewModel {
    func setTargetFormat(_ format: ImageFormat) async {
        self.targetFormat = format
    }

    func setCompressionMode(_ mode: ImageFile.CompressionMode) async {
        self.compressionMode = mode
    }

    func setQuality(_ q: ImageFile.CompressionQuality) async {
        self.quality = q
    }

    func setTargetSizeKB(_ kb: Double) async {
        self.targetSizeKB = kb
    }

    func setResampleWidth(_ w: Int) async {
        self.resampleWidth = w
    }
}
