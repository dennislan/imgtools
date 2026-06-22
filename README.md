# ImgTool

**A native macOS image format converter & compressor** — built with SwiftUI, powered by system `sips`.

Drag and drop images, convert formats, compress files, and process batches — all with a clean native interface. Zero dependencies. Pure macOS.

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![Language](https://img.shields.io/badge/language-Swift%205.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-blue)

## Features

- **Format Conversion** — Convert between 8 formats: PNG, JPEG, TIFF, GIF, BMP, PDF, OpenEXR, JPEG 2000
- **Batch Processing** — Drag and drop multiple files at once
- **Three Compression Modes**:
  - Quality level (Low / Medium / High / Best)
  - Target size (specify KB/MB)
  - Resolution resize (width / height)
- **Native macOS UI** — SwiftUI with hidden title bar, drag-and-drop support, real-time progress
- **Zero Dependencies** — Wraps the system `/usr/bin/sips` command. No frameworks, no libraries.
- **Safe by Design** — Never overwrites originals. Output files are placed alongside originals with `_processed` suffix.

## Supported Formats

| Action | Formats |
|--------|---------|
| **Input** | PNG, JPEG, TIFF, GIF, BMP, PSD, PDF, HEIC/HEIF, RAW, OpenEXR, JPEG 2000 |
| **Output** | PNG, JPEG, TIFF, GIF, BMP, PDF, OpenEXR, JPEG 2000 |

## Screenshots

<!-- Add screenshots once available: -->
<!-- ![Screenshot](docs/screenshot.png) -->

## Quick Start

### Prerequisites

- macOS 13.0 (Ventura) or later
- Xcode 15+ (to build)

### Build

```bash
# Open in Xcode
open ImgTool.xcodeproj

# Or build from terminal
xcodebuild -scheme ImgTool -destination 'platform=macOS' build
```

### Run

```bash
open ./build/Debug/ImgTool.app
```

## Architecture

```
ImgTool/
  ImgToolApp.swift            # @main entry point
  Models/ImageFile.swift      # Domain models: formats, configs, results
  Services/SipsEngine.swift   # Core engine — wraps /usr/bin/sips
  ViewModels/ContentViewModel.swift  # State management
  Views/
    MainView.swift            # Full UI: header, drop zone, config, file list
    FileRowView.swift         # Per-image row with thumbnail & status
    ProgressBarView.swift     # Batch progress indicator
    ResultSummaryView.swift   # Results summary with savings stats
  Utilities/FileSizeFormatter.swift  # Human-readable file sizes
```

## How It Works

ImgTool wraps the macOS system utility `/usr/bin/sips`:

```bash
# Format conversion
sips -s format jpeg input.png --out output.jpg

# Quality compression
sips -s format jpeg -s formatOptions high input.png --out output.jpg

# Resize
sips --resampleWidth 800 input.jpg --out output.jpg
```

The app provides a GUI around these operations with batch processing, progress tracking, and error handling.

## Testing

```bash
# Run all tests
xcodebuild test -scheme ImgTool

# Run specific test class
xcodebuild test -scheme ImgTool \
  -only-testing:ImgToolTests/SipsEngineTests
```

Test coverage targets 80%+. Tests include unit tests for the sips engine, file size formatter, and view models.

## Constraints

- **macOS 13.0+ only** — Uses SwiftUI and modern APIs
- **No third-party dependencies** — Only system frameworks + `sips`
- **All errors surfaced** — No silent failures
- **Originals never modified** — Output always goes to same directory with `_processed` suffix
- **User-facing text in Chinese** — The app UI displays Chinese

## License

MIT

## Acknowledgments

Built with [SwiftUI](https://developer.apple.com/xcode/swiftui/) and powered by Apple's [`sips`](https://developer.apple.com/library/archive/documentation/Darwin/Reference/ManPages/man1/sips.1.html) scriptable image-processing system.
