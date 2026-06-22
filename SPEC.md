# Spec: ImgTool - macOS 图片格式转换与压缩工具

## Objective

开发一款 macOS 原生图片处理小工具，调用系统 `sips` 命令实现图片格式转换和压缩功能。面向普通 macOS 用户，提供直观的图形界面，支持单文件和批量处理。

### 用户故事
- 作为普通用户，我想快速将一张图片从 PNG 转为 JPEG（或反之），并控制输出质量
- 作为普通用户，我想一次性选中多个图片文件进行批量格式转换
- 作为普通用户，我想批量压缩图片以减小体积，同时可自定义压缩质量/目标大小/分辨率

### 成功标准
- [ ] 支持单文件拖入 → 格式转换 → 输出到同级目录
- [ ] 支持多文件拖入 → 批量格式转换 → 全部输出到各自同级目录
- [ ] 支持单文件拖入 → 压缩（质量/目标大小/分辨率三种模式）→ 输出
- [ ] 支持多文件拖入 → 批量压缩 → 输出
- [ ] 显示每张图片的缩略图、原始大小、处理后预估大小
- [ ] 处理进度实时可见
- [ ] 错误处理友好（不支持的文件、权限问题等）
- [ ] 应用可正常打包为 `.app` 并在 macOS 上运行

## Tech Stack

| 项目 | 选择 |
|------|------|
| 语言 | Swift 5.9+ |
| UI 框架 | SwiftUI |
| 目标平台 | macOS 13.0+ (Ventura) |
| 后端引擎 | 系统 `sips` 命令 (`/usr/bin/sips`) |
| 构建工具 | Xcode / Swift Package Manager |
| 额外依赖 | 无（纯系统调用，零第三方依赖） |

### `sips` 支持的格式
- **输入**：png, jpg/jpeg, tif/tiff, gif, bmp, psd, pdf, heic/heif, raw, exr, jp2
- **输出**：png, jpg, tif, gif, bmp, pdf, exr, jp2

## Commands

```bash
# 构建
xcodebuild -scheme ImgTool -destination 'platform=macOS' build

# 运行
open ./build/Debug/ImgTool.app

# 测试 sips 可用性
/usr/bin/sips -g all /dev/null

# 格式转换示例 (sips)
/usr/bin/sips -s format jpeg input.png --out output.jpg
/usr/bin/sips -s format png input.jpg --out output.png

# 压缩示例 - 质量 (sips)
/usr/bin/sips -s format jpeg -s formatOptions low input.png --out output.jpg
# formatOptions: low, med, high, best

# 压缩示例 - 分辨率缩放 (sips)
/usr/bin/sips --resampleWidth 800 input.jpg --out output.jpg
/usr/bin/sips --resampleHeight 600 input.jpg --out output.jpg
```

## Project Structure

```
ImgTool/
├── ImgTool.xcodeproj/          # Xcode 项目文件
├── ImgTool/
│   ├── ImgToolApp.swift        # App 入口
│   ├── Info.plist              # 权限声明
│   │
│   ├── Models/
│   │   ├── ImageFile.swift     # 单张图片数据模型
│   │   ├── ProcessConfig.swift # 处理配置（格式/压缩参数）
│   │   └── ProcessingResult.swift # 处理结果
│   │
│   ├── Services/
│   │   ├── SipsEngine.swift    # sips 命令封装，核心处理逻辑
│   │   ├── FileWatcher.swift   # 拖拽文件监听
│   │   └── ProgressManager.swift # 批量任务进度管理
│   │
│   ├── Views/
│   │   ├── MainView.swift      # 主窗口布局
│   │   ├── DropZoneView.swift  # 拖拽区域（支持单/批量）
│   │   ├── ImageThumbnailView.swift # 图片缩略图卡片
│   │   ├── ConfigPanelView.swift # 配置面板（格式/压缩选项）
│   │   ├── ProgressBarView.swift # 进度条组件
│   │   └── ResultSummaryView.swift # 处理结果汇总
│   │
│   └── Utilities/
│       ├── FileSizeFormatter.swift # 文件大小格式化
│       └── String+Extensions.swift # 通用扩展
│
├── ImgToolTests/
│   ├── SipsEngineTests.swift   # sips 服务单元测试
│   └── FileSizeFormatterTests.swift
│
└── ImgToolUITests/
    └── MainFlowUITests.swift   # UI 流程测试
```

## Code Style

```swift
// 命名约定
// 类型：PascalCase (ImageFile, SipsEngine, MainView)
// 属性/方法：camelCase (selectedFiles, convertImage)
// 常量：camelCase (defaultQuality, supportedFormats)
// 协议：形容词或名词后缀 (-able, -ible, 或纯名词如 FileManager)

// 示例：服务层代码
struct ImageFile {
    let url: URL
    let thumbnail: NSImage?
    let fileSize: Int
    let fileName: String
    var fileExtension: String { url.pathExtension.lowercased() }
    
    // 计算属性，描述当前状态
    var isSupported: Bool {
        SupportedFormats.allCases.contains(fileExtension)
    }
}

// 示例：sips 引擎调用
enum CompressionQuality: String, CaseIterable, Identifiable {
    case low = "low"
    case medium = "med"
    case high = "high"
    case best = "best"
    
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .low: return "低 (约 25%)"
        case .medium: return "中 (约 50%)"
        case .high: return "高 (约 75%)"
        case .best: return "最佳 (约 90%)"
        }
    }
}

final class SipsEngine {
    func convert(image: ImageFile, to format: ImageFormat, config: ProcessConfig) async throws -> URL {
        let outputURL = image.url.deletingLastPathComponent()
            .appendingPathComponent("\(image.fileNameWithoutExtension).\(format.rawValue)")
        
        var arguments = ["-s", "format", format.rawValue, "--out", outputURL.path]
        
        if format == .jpeg || format == .tif {
            arguments += ["-s", "formatOptions", config.quality.rawValue]
        }
        
        if let width = config.resampleWidth {
            arguments += ["--resampleWidth", "\(width)"]
        }
        
        try await executeSips(arguments: arguments)
        return outputURL
    }
}
```

## Testing Strategy

### 单元测试 (目标覆盖率 80%+)
- **框架**：XCTest（Xcode 内置）
- **位置**：`ImgToolTests/`
- **内容**：
  - `SipsEngineTests`：验证命令拼装正确性、参数校验
  - `FileSizeFormatterTests`：验证 KB/MB/GB 转换
  - `ImageFileTests`：验证文件信息提取

### UI 测试
- **框架**：XCUITest
- **位置**：`ImgToolUITests/`
- **内容**：
  - 拖入单文件 → 配置 → 执行 → 验证输出
  - 拖入多文件 → 批量转换 → 验证结果
  - 错误场景：不支持的格式、磁盘空间不足

### 验收标准
- [ ] 所有 Service 层代码有单元测试覆盖
- [ ] 核心流程有 UI 测试覆盖
- [ ] `sips` 命令调用有集成测试（实际执行）

## Boundaries

### Always (必须做)
- 在执行 `sips` 前验证输入文件存在且可读
- 批量处理时逐个报告进度，失败不中断整体流程
- 所有用户可配置的参数必须有合理的默认值
- 错误信息用中文显示，清晰易懂
- 处理完成后自动 Finder 定位输出文件（可选）

### Ask First (需先询问)
- 添加任何第三方依赖（目前计划零依赖）
- 修改 Info.plist 中的权限声明（如文件系统完整访问权限）
- 增加超出 `sips` 原生支持的新格式（如 WebP）
- 修改目标 macOS 版本（当前定为 13.0+）

### Never (禁止做)
- 硬编码 `sips` 路径（必须用 `/usr/bin/sips` 系统路径）
- 静默失败——任何错误必须告知用户
- 删除或覆盖原始文件（始终输出新文件）
- 在后台线程直接操作 UI 组件
- 引入图像解码/编码逻辑（完全委托给 `sips`）

## Success Criteria

1. **功能完整**：单文件转换、批量转换、单文件压缩、批量压缩四种模式均可正常工作
2. **压缩三模式**：质量等级（low/med/high/best）、目标大小（KB/MB）、分辨率缩放均能正确调用 `sips`
3. **批量处理**：拖入任意数量图片，全部显示缩略图和处理配置，一键执行
4. **输出路径**：处理后的文件自动保存到原文件同级目录，文件名保留原名仅改扩展名
5. **元数据保留**：使用 `sips` 默认行为（保留 EXIF）
6. **错误处理**：不支持的格式给出提示，处理失败不影响其他文件
7. **零依赖**：不引入任何第三方库，仅调用系统 `sips`

## Open Questions

无。以上问题均已回答。
