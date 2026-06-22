import XCTest
@testable import ImgTool

final class FileSizeFormatterTests: XCTestCase {

    func testFormatZero() {
        XCTAssertEqual(FileSizeFormatter.format(0), "0 B")
    }

    func testFormatNegative() {
        XCTAssertEqual(FileSizeFormatter.format(-1), "0 B")
    }

    func testFormatBytes() {
        XCTAssertEqual(FileSizeFormatter.format(100), "100 B")
    }

    func testFormatExactly1KB() {
        XCTAssertEqual(FileSizeFormatter.format(1024), "1.0 KB")
    }

    func testFormat1_5KB() {
        XCTAssertEqual(FileSizeFormatter.format(1536), "1.5 KB")
    }

    func testFormat1_5MB() {
        XCTAssertEqual(FileSizeFormatter.format(1_572_864), "1.5 MB")
    }

    func testFormat1_5GB() {
        XCTAssertEqual(FileSizeFormatter.format(1_610_612_736), "1.5 GB")
    }

    func testFormatJustUnder1KB() {
        XCTAssertEqual(FileSizeFormatter.format(1023), "1023 B")
    }

    func testFormatJustOver1KB() {
        XCTAssertEqual(FileSizeFormatter.format(1025), "1.0 KB")
    }

    func testFormatJustOver1MB() {
        XCTAssertEqual(FileSizeFormatter.format(1_048_576), "1.0 MB")
    }

    // MARK: - formatCompact

    func testFormatCompactZero() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(0), "0B")
    }

    func testFormatCompactNegative() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(-1), "0B")
    }

    func testFormatCompactBytes() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(512), "512B")
    }

    func testFormatCompactKB() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(1536), "1.5KB")
    }

    func testFormatCompactMB() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(1_572_864), "1.5MB")
    }

    func testFormatCompactGB() {
        XCTAssertEqual(FileSizeFormatter.formatCompact(1_610_612_736), "1.5GB")
    }
}
