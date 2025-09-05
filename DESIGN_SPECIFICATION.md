# Reverse Voice iOS App - 设计规范

## 项目概述

**应用名称**: Reverse Voice  
**平台**: iOS (iPhone)  
**核心功能**: 音频录制、播放原始音频、播放反转音频、音频导出  
**设计理念**: 简洁、直观、符合苹果Human Interface Guidelines

## 功能需求分析

### 核心功能
1. **音频录制**: 高质量音频捕获，实时波形显示
2. **双模式播放**: 原始音频播放 + 反转音频播放
3. **音频管理**: 录音列表、删除、重命名、搜索
4. **音频导出**: 支持多种格式导出和分享
5. **高级设置**: 音频质量配置、界面主题设置

### 用户体验目标
- 启动到录制 < 2秒
- 操作响应时间 < 100ms
- 直观的音频可视化
- 无缝的播放切换体验

## UI/UX架构设计

### 应用架构
```
UITabBarController (主容器)
├── 录制 (Record) - UINavigationController
│   └── RecordViewController
├── 音频库 (Library) - UINavigationController
│   ├── AudioLibraryViewController
│   └── AudioDetailViewController
└── 设置 (Settings) - UINavigationController
    ├── SettingsViewController
    └── AboutViewController
```

### 界面流程图
```
启动界面 → 权限请求 → 主界面(录制Tab)
    ↓
录制界面 ← → 音频库界面 ← → 设置界面
    ↓           ↓              ↓
 播放预览    音频详情        配置选项
    ↓           ↓              ↓
 保存录音    编辑/导出       保存设置
```

## 界面设计详情

### 1. 录制界面 (Record Tab)

#### 布局结构
```
┌─────────────────────────────────┐
│           导航栏                │
│        "录制" + 设置按钮         │
├─────────────────────────────────┤
│                                 │
│         波形显示区域             │
│       (实时音频可视化)           │
│                                 │
├─────────────────────────────────┤
│                                 │
│        录制时长显示              │
│         00:00:00                │
│                                 │
├─────────────────────────────────┤
│                                 │
│      ●    录制按钮    ●          │
│     (大型圆形按钮)              │
│                                 │
├─────────────────────────────────┤
│                                 │
│     播放控制区域                │
│   [原始] [反转] 播放按钮         │
│                                 │
└─────────────────────────────────┘
```

#### 核心组件
- **录制按钮**: 76pt圆形按钮，红色背景，录制时脉动效果
- **波形显示**: 实时音频波形，渐变色彩，高度响应音量
- **时长指示器**: SF Mono字体，精确到毫秒
- **播放控制**: 分段控制器切换模式 + 标准播放按钮

### 2. 音频库界面 (Library Tab)

#### 布局结构
```
┌─────────────────────────────────┐
│     导航栏 + 搜索 + 编辑         │
├─────────────────────────────────┤
│  📁 录音 1                      │
│     2024-01-15 14:30 | 00:45   │
├─────────────────────────────────┤
│  📁 录音 2                      │
│     2024-01-15 10:20 | 01:20   │
├─────────────────────────────────┤
│  📁 录音 3                      │
│     2024-01-14 18:45 | 00:32   │
└─────────────────────────────────┘
```

#### 功能特性
- **搜索功能**: 实时搜索录音标题
- **排序选项**: 按时间、名称、时长排序
- **批量操作**: 多选删除、导出
- **滑动操作**: 左滑删除、右滑分享

### 3. 设置界面 (Settings Tab)

#### 设置分组
```
音频设置
├── 录音质量 (44.1kHz / 48kHz)
├── 导出格式 (AAC / MP3 / WAV)
└── 自动保存 (开启/关闭)

界面设置
├── 外观主题 (跟随系统/浅色/深色)
├── 波形样式 (线条/柱状/圆点)
└── 动画效果 (开启/关闭)

其他
├── iCloud同步 (开启/关闭)
├── 关于应用
└── 用户反馈
```

## 视觉设计系统

### 颜色规范
```swift
// 主题色彩
primary: #007AFF (iOS蓝)
secondary: #34C759 (绿色 - 播放)
accent: #FF3B30 (红色 - 录制)
warning: #FF9500 (橙色 - 警告)

// 系统色彩
background: systemBackground
secondaryBackground: secondarySystemBackground
labelPrimary: label
labelSecondary: secondaryLabel
```

### 字体规范
```swift
// 标题字体
navigationTitle: .largeTitle (34pt, bold)
sectionHeader: .title2 (22pt, semibold)

// 正文字体
bodyText: .body (17pt, regular)
caption: .caption (12pt, regular)

// 特殊字体
timeDisplay: .monospacedDigitSystemFont(17pt, .medium)
```

### 组件规范

#### 录制按钮
- 尺寸: 76pt × 76pt
- 圆角: 38pt (完全圆形)
- 颜色: 未录制时灰色，录制时红色
- 动效: 录制时1.2秒周期缩放动画

#### 波形显示
- 高度: 120pt
- 采样间隔: 2pt
- 线条宽度: 2pt
- 渐变: 从主色到透明

## 技术架构设计

### 核心框架
```
UIKit (界面框架)
├── UITabBarController (主容器)
├── UINavigationController (导航管理)
└── UITableViewController (列表界面)

AVFoundation (音频处理)
├── AVAudioSession (音频会话管理)
├── AVAudioRecorder (录音功能)
├── AVAudioPlayer (播放功能)
└── AVAudioEngine (音频处理引擎)

Core Data (数据持久化)
└── AudioRecording Entity (录音数据模型)
```

### 数据模型

#### AudioRecording实体
```swift
class AudioRecording: NSManagedObject {
    @NSManaged var id: String
    @NSManaged var title: String
    @NSManaged var filePath: String
    @NSManaged var duration: TimeInterval
    @NSManaged var createdDate: Date
    @NSManaged var fileSize: Int64
}
```

#### 用户设置
```swift
struct AppSettings {
    var recordingQuality: AudioQuality = .standard
    var exportFormat: ExportFormat = .aac
    var autoSave: Bool = true
    var appearanceMode: AppearanceMode = .system
    var waveformStyle: WaveformStyle = .line
}
```

### 音频处理架构

#### 录制流程
```
音频输入 → AVAudioSession配置 → AVAudioRecorder → 文件保存
    ↓
实时监控 → 音频级别获取 → 波形数据生成 → UI更新
```

#### 播放流程
```
音频文件 → AVAudioPlayer → 标准播放
    ↓
音频文件 → AVAudioEngine → 反转处理 → 输出播放
```

## 实现指导方针

### 开发优先级

#### 第一阶段 (MVP)
1. 基础录音功能
2. 简单播放功能
3. 基础文件管理
4. 基本UI界面

#### 第二阶段 (核心功能)
1. 反转音频播放
2. 波形可视化
3. 音频导出功能
4. 设置配置

#### 第三阶段 (高级功能)
1. iCloud同步
2. Siri快捷指令
3. 小组件支持
4. 高级音频处理

### 性能要求
- 应用启动时间: < 2秒
- 录制延迟: < 100ms
- 内存占用: < 50MB (录制时)
- 电池优化: 后台录制30分钟内耗电 < 5%

### 兼容性
- 最低版本: iOS 14.0
- 设备支持: iPhone 8及以上
- 适配: 支持所有屏幕尺寸
- 暗黑模式: 完全适配

## 用户体验优化

### 交互细节
1. **触觉反馈**: 重要操作提供触觉反馈
2. **动画流畅**: 所有转场动画60fps
3. **状态提示**: 清晰的加载和错误状态
4. **无障碍**: VoiceOver完整支持

### 错误处理
1. **权限处理**: 友好的麦克风权限引导
2. **存储空间**: 智能存储空间管理和提醒
3. **网络错误**: 离线模式完整功能
4. **崩溃恢复**: 录制数据自动恢复

---

*设计版本: v1.0*  
*最后更新: 2024年*  
*状态: 详细设计阶段*