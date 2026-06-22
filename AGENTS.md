# ImgTool — Agent Notes

## What This Is

macOS native image format converter & compressor. SwiftUI app wrapping `/usr/bin/sips`. Zero third-party dependencies. macOS 13.0+, Swift 5.9+.

## Build & Run

```bash
xcodebuild -scheme ImgTool -destination 'platform=macOS' build
open ./build/Debug/ImgTool.app
```

No package manager, no `swift build`. Xcode project only (`ImgTool.xcodeproj`).

## Architecture

- **Entry**: `ImgTool/ImgToolApp.swift` → `ContentView` (no separate ContentView.swift file, view is in Views/)
- **State**: `ContentViewModel` (`@MainActor`, `ObservableObject`) owns image list, config, and processing state
- **Engine**: `SipsEngine.shared` singleton — synchronous `Process` wrapper around `/usr/bin/sips` (despite `async` API, uses `waitUntilExit`)
- **Models**: All in `ImageFile.swift` — `ImageFile`, `ImageFormat`, `ProcessingResult`, `ProcessConfig`, `CompressionQuality`, `CompressionMode` are all nested/colocated there

## Key Gotchas

- `sips` only supports quality levels (`low`/`med`/`high`/`best`), not target file size. Target-size mode estimates quality from ratio (see `SipsEngine.estimateQuality`)
- Quality settings only apply to JPEG and TIFF output (`ImageFormat.supportsQuality`)
- `SipsEngine` is `@MainActor` but blocks the thread with `waitUntilExit` — processing is not truly async
- Output files are written to same directory as input, with `_processed` suffix
- Never overwrite originals (project constraint)
- All user-facing error messages are in Chinese
- Debug logging via `kImgToolDebugSips` / `kImgToolDebugViewModel` compile-time flags (true in DEBUG)

## Constraints (from SPEC.md)

- **Never** add third-party dependencies
- **Never** hardcode sips path (use `/usr/bin/sips`)
- **Never** silently fail — all errors must surface
- **Never** overwrite or delete original files
- **Ask first** before: adding deps, modifying Info.plist permissions, adding non-sips formats (e.g. WebP), changing macOS deployment target

## File Map (actual, not spec)

```
ImgTool/
  ImgToolApp.swift          # @main App entry
  Info.plist                # NSHighResolutionCapable, LSMinimumSystemVersion
  Models/ImageFile.swift    # ImageFile, ImageFormat, ProcessingResult, ProcessConfig, enums
  Services/SipsEngine.swift # Core sips wrapper, SipsError
  ViewModels/ContentViewModel.swift
  Views/MainView.swift
  Views/FileRowView.swift
  Views/ProgressBarView.swift
  Views/ResultSummaryView.swift
  Utilities/FileSizeFormatter.swift
```

Note: SPEC.md lists more files (DropZoneView, ConfigPanelView, ImageThumbnailView, String+Extensions) that don't exist yet. The `generate_project.py` and `create_xcode_project.py` scripts are scaffolding tools, not build tools — don't rely on them for builds.

## Tests

No test targets exist yet (`ImgToolTests/`, `ImgToolUITests/` from spec are not created). When adding tests, use XCTest framework.
