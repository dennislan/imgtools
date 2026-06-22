# Implementation Plan: ImgTool

## Components & Dependencies

```
Phase 1: Foundation
  ├── Models (ImageFile, ProcessConfig, ProcessingResult)
  ├── Utilities (FileSizeFormatter)
  └── Services: SipsEngine

Phase 2: UI Core (depends on Phase 1)
  ├── ImgToolApp (App entry)
  ├── MainView (layout shell)
  └── DropZoneView (file drag-drop)

Phase 3: UI Panels (depends on Phase 2)
  ├── ImageThumbnailView
  ├── ConfigPanelView
  └── ProgressBarView

Phase 4: Results & Polish (depends on Phase 3)
  ├── ResultSummaryView
  ├── ProgressManager (bulk task management)
  └── Error handling, polish, Info.plist
```

## Implementation Order

### Phase 1: Models + Engine (Day 1)
Build the data layer and core logic first. This is pure Swift, no UI, easy to test.

1. **Models** — `ImageFile`, `ProcessConfig`, `ProcessingResult`
2. **Utilities** — `FileSizeFormatter`
3. **Services** — `SipsEngine` (async, runs `/usr/bin/sips` with arguments)

**Verification**: `xcodebuild test` passes, `sips` commands actually work

### Phase 2: App Shell + Drop Zone (Day 2)
Build the window and get files into the app.

4. **App entry** — `ImgToolApp.swift` with window configuration
5. **MainView** — Three-zone layout: drop zone top, config panel middle, results bottom
6. **DropZoneView** — Support drag & drop single/multiple image files, show preview thumbnails

**Verification**: Drop files, see thumbnails appear in list

### Phase 3: Config + Action (Day 3)
Add the user-facing controls.

7. **ImageThumbnailView** — Per-file card with thumbnail, name, size, status
8. **ConfigPanelView** — Format selector (dropdown), compression mode selector (quality/size/resolution), quality slider, target size input, resolution input
9. **ProgressBarView** — Inline progress per file + overall progress

**Verification**: Select files + configure + run → output appears in file browser

### Phase 4: Results + Polish (Day 4)
Tie everything together and polish.

10. **ResultSummaryView** — Success/fail summary, show before/after sizes
11. **ProgressManager** — Orchestrate bulk tasks, track each file's state
12. **Info.plist** — Request file system access if needed
13. **Error handling** — Invalid files, sips failures, disk full
14. **Visual polish** — Clean, modern macOS aesthetic (SF Symbols, appropriate spacing)

**Verification**: Full workflow end-to-end with 5+ files, error handling tested

## Risks & Mitigations

| Risk | Mitigation |
|------|-----------|
| `sips` doesn't support HEIC formatOptions | Detect HEIC→JPEG conversion, use med/best quality as default |
| `sips` doesn't support target-size compression (only quality levels) | Map target size to estimated quality using a heuristic (file size ratio → quality level) |
| Large images take a long time | Show per-file progress, don't block UI |
| PSD/RAW files need Apple developer tools installed | Show warning if `sips` returns unsupported format |

## Key Technical Decisions

1. **Target-size compression**: Since `sips` only supports quality levels (low/med/high/best) not target file size, we'll estimate quality from the target size ratio:
   - ratio > 0.5 → "best"
   - ratio 0.2-0.5 → "high"  
   - ratio 0.1-0.2 → "med"
   - ratio < 0.1 → "low"

2. **Async execution**: Use `Process` with async/await (non-blocking), read stdout/stderr for progress/error

3. **Threading**: All UI updates on main actor, `sips` execution on background actor

4. **State management**: Use `@StateObject` for `ProgressManager`, pass config through `@Binding`

## Verification Checkpoints

After each phase:
- [ ] Build succeeds with zero warnings
- [ ] Phase-specific functionality works (tested manually)
- [ ] Code follows naming conventions from SPEC.md
