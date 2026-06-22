# ImgTool

**一个 macOS 原生图片格式转换器与压缩工具** — 基于 SwiftUI 构建，由系统 `sips` 驱动。

拖放图片即可转换格式、压缩文件、批量处理 —— 全部通过简洁的原生界面完成。零依赖，纯 macOS。

![平台](https://img.shields.io/badge/platform-macOS%2013%2B-lightgrey)
![语言](https://img.shields.io/badge/language-Swift%205.9%2B-orange)
![许可证](https://img.shields.io/badge/license-MIT-blue)

## 功能特性

- **格式转换** — 支持 8 种格式互转：PNG、JPEG、TIFF、GIF、BMP、PDF、OpenEXR、JPEG 2000
- **批量处理** — 一次拖入多张图片，一键处理
- **三种压缩模式**：
  - 质量等级（低 / 中 / 高 / 最佳）
  - 目标大小（指定 KB/MB）
  - 分辨率缩放（宽 / 高）
- **原生 macOS 界面** — SwiftUI 打造，隐藏标题栏，支持拖放与实时进度
- **零依赖** — 仅调用系统 `/usr/bin/sips` 命令，无需任何第三方框架或库
- **安全设计** — 绝不覆盖原始文件，输出文件保存在原文件同级目录，带 `_processed` 后缀

## 支持的格式

| 操作 | 格式 |
|------|------|
| **输入** | PNG、JPEG、TIFF、GIF、BMP、PSD、PDF、HEIC/HEIF、RAW、OpenEXR、JPEG 2000 |
| **输出** | PNG、JPEG、TIFF、GIF、BMP、PDF、OpenEXR、JPEG 2000 |

## 截图

<!-- 待补充： -->
<!-- ![截图](docs/screenshot.png) -->

## 快速开始

### 环境要求

- macOS 13.0 (Ventura) 或更高版本
- Xcode 15+（用于构建）

### 构建

```bash
# 用 Xcode 打开
open ImgTool.xcodeproj

# 或通过终端构建
xcodebuild -scheme ImgTool -destination 'platform=macOS' build
```

### 运行

```bash
open ./build/Debug/ImgTool.app
```

## 项目结构

```
ImgTool/
  ImgToolApp.swift            # @main 入口
  Models/ImageFile.swift      # 数据模型：格式枚举、配置、处理结果
  Services/SipsEngine.swift   # 核心引擎 — 封装 /usr/bin/sips
  ViewModels/ContentViewModel.swift  # 状态管理
  Views/
    MainView.swift            # 完整界面：头部、拖放区、配置面板、文件列表
    FileRowView.swift         # 单张图片行：缩略图、名称、状态
    ProgressBarView.swift     # 批量进度指示器
    ResultSummaryView.swift   # 处理结果汇总与节省统计
  Utilities/FileSizeFormatter.swift  # 文件大小格式化
```

## 工作原理

ImgTool 封装了 macOS 系统工具 `/usr/bin/sips`：

```bash
# 格式转换
sips -s format jpeg input.png --out output.jpg

# 质量压缩
sips -s format jpeg -s formatOptions high input.png --out output.jpg

# 缩放
sips --resampleWidth 800 input.jpg --out output.jpg
```

应用在这些操作之上提供了图形界面、批量处理、进度追踪和错误处理。

## 测试

```bash
# 运行全部测试
xcodebuild test -scheme ImgTool

# 运行特定测试类
xcodebuild test -scheme ImgTool \
  -only-testing:ImgToolTests/SipsEngineTests
```

测试目标覆盖率 80% 以上。包含对 sips 引擎、文件大小格式化器和视图模型的单元测试。

## 约束

- **仅支持 macOS 13.0+** — 使用 SwiftUI 与现代 API
- **无第三方依赖** — 仅使用系统框架 + `sips`
- **不静默失败** — 所有错误都会向用户展示
- **绝不修改原始文件** — 输出始终保存在原文件同级目录，文件名带 `_processed` 后缀
- **界面文字为中文** — 应用 UI 使用中文显示

## 许可证

MIT

## 致谢

使用 [SwiftUI](https://developer.apple.com/xcode/swiftui/) 构建，由 Apple 的 [`sips`](https://developer.apple.com/library/archive/documentation/Darwin/Reference/ManPages/man1/sips.1.html) 脚本图像处理系统驱动。
