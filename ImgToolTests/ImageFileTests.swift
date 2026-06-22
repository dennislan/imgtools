import XCTest
@testable import ImgTool

final class ImageFileTests: XCTestCase {

    // MARK: - Init

    func testInitSetsProperties() throws {
        let url = URL(fileURLWithPath: "/tmp/test_image.png")
        let imageFile = ImageFile(url: url)

        XCTAssertEqual(imageFile.fileName, "test_image.png")
        XCTAssertEqual(imageFile.fileExtension, "png")
        XCTAssertEqual(imageFile.fileNameWithoutExtension, "test_image")
        XCTAssertNotNil(imageFile.id)
    }

    func testInitWithRealFile() throws {
        let testURL = try createTestPNG()
        defer { try? FileManager.default.removeItem(at: testURL) }

        let imageFile = ImageFile(url: testURL)

        XCTAssertEqual(imageFile.fileName, testURL.lastPathComponent)
        XCTAssertGreaterThan(imageFile.fileSize, 0, "File size should be positive for a real file")
    }

    func testInitWithJPGExtension() {
        let url = URL(fileURLWithPath: "/tmp/photo.jpg")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.fileExtension, "jpg")
    }

    func testInitWithJPEGExtension() {
        let url = URL(fileURLWithPath: "/tmp/photo.jpeg")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.fileExtension, "jpeg")
    }

    func testInitWithTIFFExtension() {
        let url = URL(fileURLWithPath: "/tmp/image.tiff")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.fileExtension, "tiff")
    }

    // MARK: - detectedFormat

    func testDetectedFormatPNG() {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .png)
    }

    func testDetectedFormatJPEG() {
        let url = URL(fileURLWithPath: "/tmp/test.jpg")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .jpeg)
    }

    func testDetectedFormatTIF() {
        let url = URL(fileURLWithPath: "/tmp/test.tif")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .tif)
    }

    func testDetectedFormatGIF() {
        let url = URL(fileURLWithPath: "/tmp/test.gif")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .gif)
    }

    func testDetectedFormatBMP() {
        let url = URL(fileURLWithPath: "/tmp/test.bmp")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .bmp)
    }

    func testDetectedFormatPDF() {
        let url = URL(fileURLWithPath: "/tmp/test.pdf")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .pdf)
    }

    func testDetectedFormatEXR() {
        let url = URL(fileURLWithPath: "/tmp/test.exr")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .exr)
    }

    func testDetectedFormatJP2() {
        let url = URL(fileURLWithPath: "/tmp/test.jp2")
        let imageFile = ImageFile(url: url)
        XCTAssertEqual(imageFile.detectedFormat, .jp2)
    }

    func testDetectedFormatJPEGExtensionNotMatch() {
        let url = URL(fileURLWithPath: "/tmp/test.jpeg")
        let imageFile = ImageFile(url: url)
        XCTAssertNil(imageFile.detectedFormat, "jpeg ext doesn't match ImageFormat.jpeg rawValue 'jpg'")
    }

    func testDetectedFormatTIFFExtensionNotMatch() {
        let url = URL(fileURLWithPath: "/tmp/test.tiff")
        let imageFile = ImageFile(url: url)
        XCTAssertNil(imageFile.detectedFormat, "tiff ext doesn't match ImageFormat.tif rawValue 'tif'")
    }

    func testDetectedFormatUnknown() {
        let url = URL(fileURLWithPath: "/tmp/test.webp")
        let imageFile = ImageFile(url: url)
        XCTAssertNil(imageFile.detectedFormat)
    }

    // MARK: - isSupportedInput

    func testIsSupportedInputPNG() {
        XCTAssertTrue(makeImageFile(ext: "png").isSupportedInput)
    }

    func testIsSupportedInputJPG() {
        XCTAssertTrue(makeImageFile(ext: "jpg").isSupportedInput)
    }

    func testIsSupportedInputJPEG() {
        XCTAssertTrue(makeImageFile(ext: "jpeg").isSupportedInput)
    }

    func testIsSupportedInputTIFF() {
        XCTAssertTrue(makeImageFile(ext: "tiff").isSupportedInput)
    }

    func testIsSupportedInputTIF() {
        XCTAssertTrue(makeImageFile(ext: "tif").isSupportedInput)
    }

    func testIsSupportedInputGIF() {
        XCTAssertTrue(makeImageFile(ext: "gif").isSupportedInput)
    }

    func testIsSupportedInputBMP() {
        XCTAssertTrue(makeImageFile(ext: "bmp").isSupportedInput)
    }

    func testIsSupportedInputPSD() {
        XCTAssertTrue(makeImageFile(ext: "psd").isSupportedInput)
    }

    func testIsSupportedInputPDF() {
        XCTAssertTrue(makeImageFile(ext: "pdf").isSupportedInput)
    }

    func testIsSupportedInputHEIC() {
        XCTAssertTrue(makeImageFile(ext: "heic").isSupportedInput)
    }

    func testIsSupportedInputHEIF() {
        XCTAssertTrue(makeImageFile(ext: "heif").isSupportedInput)
    }

    func testIsSupportedInputEXR() {
        XCTAssertTrue(makeImageFile(ext: "exr").isSupportedInput)
    }

    func testIsSupportedInputJP2() {
        XCTAssertTrue(makeImageFile(ext: "jp2").isSupportedInput)
    }

    func testIsSupportedInputRAW() {
        XCTAssertTrue(makeImageFile(ext: "raw").isSupportedInput)
    }

    func testIsNotSupportedInputWebP() {
        XCTAssertFalse(makeImageFile(ext: "webp").isSupportedInput)
    }

    func testIsNotSupportedInputSVG() {
        XCTAssertFalse(makeImageFile(ext: "svg").isSupportedInput)
    }

    func testIsNotSupportedInputTXT() {
        XCTAssertFalse(makeImageFile(ext: "txt").isSupportedInput)
    }

    // MARK: - Equatable

    func testEquatableSameID() {
        let id = UUID()
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let a = ImageFile(id: id, url: url)
        let b = ImageFile(id: id, url: url)
        XCTAssertEqual(a, b)
    }

    func testEquatableDifferentID() {
        let url = URL(fileURLWithPath: "/tmp/test.png")
        let a = ImageFile(id: UUID(), url: url)
        let b = ImageFile(id: UUID(), url: url)
        XCTAssertNotEqual(a, b)
    }

    // MARK: - ImageFormat

    func testImageFormatDisplayName() {
        XCTAssertEqual(ImageFormat.png.displayName, "PNG")
        XCTAssertEqual(ImageFormat.jpeg.displayName, "JPEG")
        XCTAssertEqual(ImageFormat.tif.displayName, "TIFF")
        XCTAssertEqual(ImageFormat.gif.displayName, "GIF")
        XCTAssertEqual(ImageFormat.bmp.displayName, "BMP")
        XCTAssertEqual(ImageFormat.pdf.displayName, "PDF")
        XCTAssertEqual(ImageFormat.exr.displayName, "OpenEXR")
        XCTAssertEqual(ImageFormat.jp2.displayName, "JPEG 2000")
    }

    func testImageFormatSupportsQuality() {
        XCTAssertTrue(ImageFormat.jpeg.supportsQuality)
        XCTAssertTrue(ImageFormat.tif.supportsQuality)
        XCTAssertFalse(ImageFormat.png.supportsQuality)
        XCTAssertFalse(ImageFormat.gif.supportsQuality)
        XCTAssertFalse(ImageFormat.bmp.supportsQuality)
        XCTAssertFalse(ImageFormat.pdf.supportsQuality)
        XCTAssertFalse(ImageFormat.exr.supportsQuality)
        XCTAssertFalse(ImageFormat.jp2.supportsQuality)
    }

    func testImageFormatRawValues() {
        XCTAssertEqual(ImageFormat.png.rawValue, "png")
        XCTAssertEqual(ImageFormat.jpeg.rawValue, "jpg")
        XCTAssertEqual(ImageFormat.tif.rawValue, "tif")
        XCTAssertEqual(ImageFormat.gif.rawValue, "gif")
        XCTAssertEqual(ImageFormat.bmp.rawValue, "bmp")
        XCTAssertEqual(ImageFormat.pdf.rawValue, "pdf")
        XCTAssertEqual(ImageFormat.exr.rawValue, "exr")
        XCTAssertEqual(ImageFormat.jp2.rawValue, "jp2")
    }

    func testImageFormatAllCases() {
        XCTAssertEqual(ImageFormat.allCases.count, 8)
    }

    // MARK: - CompressionQuality

    func testCompressionQualityDisplayNames() {
        XCTAssertEqual(ImageFile.CompressionQuality.low.displayName, "低")
        XCTAssertEqual(ImageFile.CompressionQuality.med.displayName, "中")
        XCTAssertEqual(ImageFile.CompressionQuality.high.displayName, "高")
        XCTAssertEqual(ImageFile.CompressionQuality.best.displayName, "最佳")
    }

    func testCompressionQualityRawValues() {
        XCTAssertEqual(ImageFile.CompressionQuality.low.rawValue, "low")
        XCTAssertEqual(ImageFile.CompressionQuality.med.rawValue, "med")
        XCTAssertEqual(ImageFile.CompressionQuality.high.rawValue, "high")
        XCTAssertEqual(ImageFile.CompressionQuality.best.rawValue, "best")
    }

    // MARK: - CompressionMode

    func testCompressionModeDisplayNames() {
        XCTAssertEqual(ImageFile.CompressionMode.none.displayName, "仅转换格式")
        XCTAssertEqual(ImageFile.CompressionMode.quality.displayName, "质量等级")
        XCTAssertEqual(ImageFile.CompressionMode.targetSize.displayName, "目标大小")
        XCTAssertEqual(ImageFile.CompressionMode.resolution.displayName, "分辨率缩放")
    }

    // MARK: - ProcessConfig

    func testProcessConfigDefaults() {
        let config = ImageFile.ProcessConfig(targetFormat: .jpeg)
        XCTAssertEqual(config.targetFormat, .jpeg)
        XCTAssertEqual(config.compressionMode, .none)
        XCTAssertEqual(config.quality, .best)
        XCTAssertNil(config.targetSizeKB)
        XCTAssertNil(config.resampleWidth)
        XCTAssertNil(config.resampleHeight)
    }

    // MARK: - Helpers

    private func makeImageFile(ext: String) -> ImageFile {
        ImageFile(url: URL(fileURLWithPath: "/tmp/test.\(ext)"))
    }

    private func createTestPNG() throws -> URL {
        let size = NSSize(width: 50, height: 50)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.green.setFill()
        NSRect(x: 0, y: 0, width: 50, height: 50).fill()
        image.unlockFocus()

        guard let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "TestError", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG"])
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("imgtool_model_test_\(UUID().uuidString).png")
        try pngData.write(to: url)
        return url
    }
}
