# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**ImgTool** — A macOS native image format converter & compressor built with SwiftUI. Wraps the system `/usr/bin/sips` command with a graphical interface for drag-and-drop batch image processing. Zero third-party dependencies.

- **Language**: Swift 5.9+
- **Platform**: macOS 13.0+ (Ventura)
- **Framework**: SwiftUI
- **Build**: Xcode project only (`ImgTool.xcodeproj`) — no `swift build`

## Build & Run

```bash
# Build
xcodebuild -scheme ImgTool -destination 'platform=macOS' build

# Run the built app
open ./build/Debug/ImgTool.app

# Run tests
xcodebuild test -scheme ImgTool

# Run a specific test class
xcodebuild test -scheme ImgTool -only-testing:ImgToolTests/SipsEngineTests

# Run a specific test method
xcodebuild test -scheme ImgTool -only-testing:ImgToolTests/FileSizeFormatterTests/testFormatZero
```

No package manager. No Swift Package Manager. Pure Xcode project.

## Architecture

```
ImgTool/
  ImgToolApp.swift            # @main entry, creates ContentView with frame constraints
  Info.plist                  # NSHighResolutionCapable, LSMinimumSystemVersion

  Models/ImageFile.swift      # All domain models in one file:
                              #   ImageFormat (enum, 8 formats), ImageFile (struct),
                              #   ProcessingResult, ProcessConfig,
                              #   CompressionQuality, CompressionMode

  Services/SipsEngine.swift   # Singleton (@MainActor) wrapping /usr/bin/sips
                              #   - processImage(_:config:) → ProcessingResult
                              #   - runSips(sipsPath:arguments:) → SipsProcessOutput
                              #   - buildArguments(...) → [String]
                              #   - estimateQuality(from:targetKB:) → CompressionQuality
                              #   SipsError enum (localized Chinese messages)

  ViewModels/ContentViewModel.swift  # @MainActor ObservableObject
                              #   - images: [ImageFile], results: [UUID: ProcessingResult]
                              #   - Config: targetFormat, compressionMode, quality, targetSizeKB, resample dims
                              #   - addFiles(_), remove(_), clearAll(), processAll()

  Views/
    MainView.swift            # ContentView — single file containing the full UI:
                              #   Header (title + clear button)
                              #   Drop zone (empty state) or HSplitView (file list left + config right)
                              #   Config panel: format picker, compression mode, quality/target/resolution inputs
                              #   File drop via NSOpenPanel or drag-and-drop
                              #   ProgressBarView + ResultSummaryView at bottom

    FileRowView.swift         # Per-image row: thumbnail, name, size badge, status icon, delete button (hover)

    ProgressBarView.swift     # Overall batch progress with gradient fill bar

    ResultSummaryView.swift   # Success/fail count, savings %, per-file result rows
                              #   ResultRowView: icon + name + size delta or error
                              #   CopyableText: double-click to copy error to pasteboard
```

## Key Files

| File | Purpose |
|------|---------|
| `ImgTool/ImgToolApp.swift` | App entry point, ContentView instantiation |
| `ImgTool/Models/ImageFile.swift` | All models & enums (single file) |
| `ImgTool/Services/SipsEngine.swift` | Core processing engine |
| `ImgTool/ViewModels/ContentViewModel.swift` | State management, file ops, batch processing |
| `ImgTool/Views/MainView.swift` | Complete UI — all panels, drop handling, file panel |
| `ImgTool/Views/FileRowView.swift` | Individual file row component |
| `ImgTool/Views/ProgressBarView.swift` | Batch progress bar |
| `ImgTool/Views/ResultSummaryView.swift` | Results summary + per-file results |
| `ImgTool/Utilities/FileSizeFormatter.swift` | Byte formatting (human + compact) |
| `ImgTool/Info.plist` | App metadata |

## Key Gotchas

- **sips path**: Always use `/usr/bin/sips` — never hardcode a custom path
- **Output naming**: Files get `_processed` suffix (e.g., `photo.png` → `photo_processed.jpg`)
- **Never overwrite originals**: Output always goes to same directory as input with `_processed` suffix
- **Error messages**: All user-facing text is in Chinese
- **SipsEngine is @MainActor but uses `waitUntilExit`**: Processing blocks the thread despite async API — not truly concurrent
- **Quality only applies to JPEG/TIFF**: `ImageFormat.supportsQuality` guards this
- **`ImageFile` Equatable by UUID + URL**, not by path — two `ImageFile`s with the same URL but different UUIDs are not equal
- **`ImageFormat.jpeg.rawValue == "jpg"`** but file extensions may be `.jpeg` — `detectedFormat` uses exact rawValue match, so `.jpeg` extension returns nil
- **Debug logging**: Controlled by compile-time flags `kImgToolDebugSips` and `kImgToolDebugViewModel` (true in DEBUG builds)

## Constraints

- **Never add third-party dependencies** — only system frameworks and `/usr/bin/sips`
- **Never silently fail** — all errors must surface to the user
- **Never overwrite or delete original files**
- **Ask before**: adding dependencies, modifying Info.plist permissions, adding non-sips formats (e.g. WebP), changing macOS deployment target

## Tests

Located in `ImgToolTests/`. Uses XCTest framework.

| Test File | Coverage |
|-----------|----------|
| `SipsEngineTests.swift` | Argument building, quality estimation, live sips execution, error cases |
| `ContentViewModelTests.swift` | addFiles, remove, clearAll, processAll (all compression modes), status |
| `FileSizeFormatterTests.swift` | format() and formatCompact() for B/KB/MB/GB, edge cases |
| `ImageFileTests.swift` | Init properties, detectedFormat, isSupportedInput, Equatable, enums |

Test helper: `createTestPNG()` generates a 100x100 solid-color PNG in `/tmp` via AppKit (`NSImage` → `NSBitmapImageRep` → PNG data).

## Implementation Status vs Spec

The SPEC.md and PLAN.md describe additional components that are **not yet implemented**:
- `DropZoneView.swift` — drop zone is inline in `MainView.swift` instead
- `ConfigPanelView.swift` — config panel is inline in `MainView.swift`
- `ImageThumbnailView.swift` — thumbnail is inline in `FileRowView.swift`
- `FileWatcher.swift` — not implemented
- `String+Extensions.swift` — not implemented
- `ImgToolUITests/` — UI test target does not exist

When adding missing spec components, check whether the inline approach in `MainView.swift` is intentional before refactoring.
