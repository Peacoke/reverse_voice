# Reverse Voice - 技术架构文档

## 系统架构概览

### 应用架构模式
采用**MVC (Model-View-Controller)** 架构模式，结合**MVVM**模式用于复杂界面逻辑。

```
┌─────────────────────────────────────────────────────────┐
│                    Reverse Voice App                    │
├─────────────────────────────────────────────────────────┤
│  Presentation Layer (View Controllers & Views)         │
│  ├── RecordViewController                              │
│  ├── AudioLibraryViewController                        │
│  ├── SettingsViewController                            │
│  └── Custom UI Components                              │
├─────────────────────────────────────────────────────────┤
│  Business Logic Layer (Models & Services)              │
│  ├── AudioRecordingService                            │
│  ├── AudioPlaybackService                             │
│  ├── AudioProcessingService                           │
│  ├── FileManagerService                               │
│  └── SettingsManager                                  │
├─────────────────────────────────────────────────────────┤
│  Data Layer (Core Data & File System)                  │
│  ├── Core Data Stack                                  │
│  ├── Audio File Storage                               │
│  └── User Defaults                                    │
├─────────────────────────────────────────────────────────┤
│  System Frameworks                                     │
│  ├── AVFoundation (音频处理)                          │
│  ├── Core Data (数据持久化)                           │
│  ├── Core Audio (低级音频处理)                         │
│  └── UIKit (用户界面)                                 │
└─────────────────────────────────────────────────────────┘
```

## 核心服务架构

### 1. 音频录制服务 (AudioRecordingService)

```swift
protocol AudioRecordingServiceProtocol {
    func startRecording() throws
    func stopRecording() throws
    func pauseRecording() throws
    func resumeRecording() throws
    
    var isRecording: Bool { get }
    var currentRecordingDuration: TimeInterval { get }
    var audioLevelHandler: ((Float) -> Void)? { get set }
}

class AudioRecordingService: NSObject, AudioRecordingServiceProtocol {
    // AVAudioRecorder configuration
    // Real-time audio level monitoring
    // File management integration
    // Permission handling
}
```

### 2. 音频播放服务 (AudioPlaybackService)

```swift
protocol AudioPlaybackServiceProtocol {
    func playAudio(at url: URL, reversed: Bool) throws
    func pausePlayback()
    func resumePlayback()
    func stopPlayback()
    
    var isPlaying: Bool { get }
    var currentPlaybackTime: TimeInterval { get }
    var duration: TimeInterval { get }
}

class AudioPlaybackService: NSObject, AudioPlaybackServiceProtocol {
    private var audioPlayer: AVAudioPlayer?
    private var audioEngine: AVAudioEngine?
    private var reversePlayer: AVAudioPlayerNode?
    
    // Standard playback with AVAudioPlayer
    // Reversed playback with AVAudioEngine
    // Seamless switching between modes
}
```

### 3. 音频处理服务 (AudioProcessingService)

```swift
protocol AudioProcessingServiceProtocol {
    func reverseAudioFile(inputURL: URL, outputURL: URL, completion: @escaping (Result<URL, Error>) -> Void)
    func generateWaveformData(from url: URL, completion: @escaping ([Float]) -> Void)
    func exportAudio(from url: URL, format: ExportFormat, quality: AudioQuality, completion: @escaping (Result<URL, Error>) -> Void)
}

class AudioProcessingService: AudioProcessingServiceProtocol {
    // Audio file reversal using AVAudioEngine
    // Waveform generation for visualization
    // Format conversion and export
    // Background processing queue
}
```

## 数据模型设计

### Core Data模型

#### AudioRecording Entity
```swift
@objc(AudioRecording)
public class AudioRecording: NSManagedObject {
    @NSManaged public var id: String
    @NSManaged public var title: String
    @NSManaged public var originalFileName: String
    @NSManaged public var reversedFileName: String?
    @NSManaged public var duration: TimeInterval
    @NSManaged public var fileSize: Int64
    @NSManaged public var createdDate: Date
    @NSManaged public var modifiedDate: Date
    @NSManaged public var isStarred: Bool
    @NSManaged public var tags: Set<String>
    
    // Computed properties
    var originalFileURL: URL? {
        return FileManagerService.shared.audioFileURL(for: originalFileName)
    }
    
    var reversedFileURL: URL? {
        guard let reversedFileName = reversedFileName else { return nil }
        return FileManagerService.shared.audioFileURL(for: reversedFileName)
    }
}
```

#### Settings Data Model
```swift
struct AppSettings: Codable {
    // Recording Settings
    var recordingQuality: RecordingQuality = .standard
    var autoSave: Bool = true
    var recordingFormat: RecordingFormat = .m4a
    
    // Playback Settings
    var playbackSpeed: Float = 1.0
    var autoPlay: Bool = false
    
    // Export Settings
    var exportFormat: ExportFormat = .aac
    var exportQuality: ExportQuality = .high
    
    // UI Settings
    var appearanceMode: AppearanceMode = .system
    var waveformStyle: WaveformStyle = .line
    var showWaveform: Bool = true
    
    // Advanced Settings
    var enableiCloudSync: Bool = false
    var enableBackgroundRecording: Bool = true
    var maxRecordingDuration: TimeInterval = 3600 // 1 hour
}
```

## 音频处理架构

### 录制音频流程

```mermaid
graph TD
    A[开始录制] --> B[配置AVAudioSession]
    B --> C[创建AVAudioRecorder]
    C --> D[设置录制参数]
    D --> E[开始录制]
    E --> F[实时监控音频级别]
    F --> G[更新UI波形]
    G --> H[录制完成?]
    H -->|否| F
    H -->|是| I[停止录制]
    I --> J[保存音频文件]
    J --> K[创建Core Data记录]
    K --> L[生成反转版本]
    L --> M[更新数据库]
```

### 反转音频处理

```swift
class AudioReverseProcessor {
    func reverseAudioFile(inputURL: URL, outputURL: URL) throws {
        let audioFile = try AVAudioFile(forReading: inputURL)
        let format = audioFile.processingFormat
        let frameCount = AVAudioFrameCount(audioFile.length)
        
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            throw AudioProcessingError.bufferCreationFailed
        }
        
        try audioFile.read(into: buffer)
        
        // Reverse the audio samples
        reverseAudioBuffer(buffer)
        
        // Write to output file
        let outputFile = try AVAudioFile(forWriting: outputURL, settings: audioFile.fileFormat.settings)
        try outputFile.write(from: buffer)
    }
    
    private func reverseAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let floatChannelData = buffer.floatChannelData else { return }
        
        let frameLength = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        
        for channel in 0..<channelCount {
            let channelData = floatChannelData[channel]
            
            // Reverse the samples in place
            for i in 0..<(frameLength / 2) {
                let temp = channelData[i]
                channelData[i] = channelData[frameLength - 1 - i]
                channelData[frameLength - 1 - i] = temp
            }
        }
    }
}
```

## 文件管理架构

### 文件存储策略

```swift
class FileManagerService {
    static let shared = FileManagerService()
    
    private let documentsDirectory: URL
    private let audioDirectory: URL
    private let tempDirectory: URL
    
    enum Directory {
        case audio
        case temp
        case export
        
        var url: URL {
            switch self {
            case .audio:
                return FileManagerService.shared.audioDirectory
            case .temp:
                return FileManagerService.shared.tempDirectory
            case .export:
                return FileManagerService.shared.audioDirectory.appendingPathComponent("Exports")
            }
        }
    }
    
    func generateUniqueFileName(extension: String = "m4a") -> String {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let uuid = UUID().uuidString.prefix(8)
        return "\(timestamp)_\(uuid).\(`extension`)"
    }
    
    func audioFileURL(for fileName: String) -> URL {
        return audioDirectory.appendingPathComponent(fileName)
    }
    
    func cleanupTemporaryFiles() {
        // Remove files older than 24 hours from temp directory
    }
    
    func calculateDirectorySize() -> Int64 {
        // Calculate total size of audio files
    }
}
```

## UI组件架构

### 自定义UI组件

#### 1. 波形视图 (WaveformView)
```swift
class WaveformView: UIView {
    var audioLevels: [Float] = [] {
        didSet {
            DispatchQueue.main.async {
                self.setNeedsDisplay()
            }
        }
    }
    
    var waveformStyle: WaveformStyle = .line
    var primaryColor: UIColor = .systemBlue
    
    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        
        switch waveformStyle {
        case .line:
            drawLineWaveform(context: context, rect: rect)
        case .bars:
            drawBarWaveform(context: context, rect: rect)
        case .dots:
            drawDotWaveform(context: context, rect: rect)
        }
    }
    
    private func drawLineWaveform(context: CGContext, rect: CGRect) {
        // Implementation for line-style waveform
    }
}
```

#### 2. 录制按钮 (RecordButton)
```swift
@IBDesignable
class RecordButton: UIButton {
    @IBInspectable var isRecording: Bool = false {
        didSet {
            updateAppearance()
        }
    }
    
    private let pulseLayer = CAShapeLayer()
    
    override func awakeFromNib() {
        super.awakeFromNib()
        setupButton()
    }
    
    private func setupButton() {
        layer.cornerRadius = bounds.width / 2
        clipsToBounds = false
        
        // Setup pulse animation layer
        setupPulseAnimation()
    }
    
    private func startPulseAnimation() {
        let pulseAnimation = CABasicAnimation(keyPath: "transform.scale")
        pulseAnimation.duration = 1.2
        pulseAnimation.fromValue = 1.0
        pulseAnimation.toValue = 1.1
        pulseAnimation.autoreverses = true
        pulseAnimation.repeatCount = .infinity
        
        layer.add(pulseAnimation, forKey: "pulse")
    }
}
```

## 性能优化策略

### 1. 音频处理优化
```swift
// 使用后台队列处理音频
private let audioProcessingQueue = DispatchQueue(label: "audio.processing", qos: .userInitiated)

// 音频缓存管理
class AudioCache {
    private let cache = NSCache<NSString, NSData>()
    
    func cacheAudioData(_ data: Data, for key: String) {
        cache.setObject(data as NSData, forKey: key as NSString)
    }
}

// 内存管理
class MemoryManager {
    func checkMemoryUsage() {
        let memoryInfo = mach_task_basic_info()
        // Monitor and cleanup if needed
    }
}
```

### 2. UI性能优化
```swift
// 异步UI更新
func updateWaveform(with levels: [Float]) {
    audioProcessingQueue.async { [weak self] in
        let waveformData = self?.processAudioLevels(levels)
        
        DispatchQueue.main.async {
            self?.waveformView.audioLevels = waveformData ?? []
        }
    }
}

// 视图复用
class AudioLibraryCell: UITableViewCell {
    static let reuseIdentifier = "AudioLibraryCell"
    
    override func prepareForReuse() {
        super.prepareForReuse()
        // Reset cell state
    }
}
```

## 错误处理架构

### 错误类型定义
```swift
enum AppError: LocalizedError {
    case audioPermissionDenied
    case recordingFailed(underlying: Error)
    case playbackFailed(underlying: Error)
    case fileNotFound(path: String)
    case exportFailed(underlying: Error)
    case insufficientStorage
    case processingTimeout
    
    var errorDescription: String? {
        switch self {
        case .audioPermissionDenied:
            return "需要麦克风权限才能录制音频"
        case .recordingFailed(let error):
            return "录制失败: \(error.localizedDescription)"
        case .playbackFailed(let error):
            return "播放失败: \(error.localizedDescription)"
        case .fileNotFound(let path):
            return "找不到文件: \(path)"
        case .exportFailed(let error):
            return "导出失败: \(error.localizedDescription)"
        case .insufficientStorage:
            return "存储空间不足"
        case .processingTimeout:
            return "处理超时"
        }
    }
}
```

### 错误处理服务
```swift
class ErrorHandlingService {
    static let shared = ErrorHandlingService()
    
    func handle(_ error: Error, in viewController: UIViewController) {
        DispatchQueue.main.async {
            let alert = UIAlertController(
                title: "错误",
                message: error.localizedDescription,
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "确定", style: .default))
            viewController.present(alert, animated: true)
        }
        
        // Log error for analytics
        logError(error)
    }
    
    private func logError(_ error: Error) {
        print("Error logged: \(error)")
        // Send to crash reporting service
    }
}
```

## 测试架构

### 单元测试结构
```swift
// AudioRecordingServiceTests.swift
class AudioRecordingServiceTests: XCTestCase {
    var recordingService: AudioRecordingService!
    
    override func setUp() {
        super.setUp()
        recordingService = AudioRecordingService()
    }
    
    func testRecordingLifecycle() {
        // Test recording start, pause, resume, stop
    }
    
    func testAudioLevelMonitoring() {
        // Test real-time audio level updates
    }
}

// AudioProcessingServiceTests.swift
class AudioProcessingServiceTests: XCTestCase {
    func testAudioReversal() {
        // Test audio reversal functionality
    }
    
    func testWaveformGeneration() {
        // Test waveform data generation
    }
}
```

### UI测试
```swift
// ReverseVoiceUITests.swift
class ReverseVoiceUITests: XCTestCase {
    func testRecordingWorkflow() {
        let app = XCUIApplication()
        app.launch()
        
        // Test complete recording workflow
        let recordButton = app.buttons["recordButton"]
        recordButton.tap()
        
        // Wait for recording to start
        sleep(2)
        
        recordButton.tap() // Stop recording
        
        // Verify audio appears in library
        app.tabBars.buttons["Library"].tap()
        XCTAssert(app.tables.cells.count > 0)
    }
}
```

## 部署和配置

### Build配置
```swift
// Debug.xcconfig
DEBUG_INFORMATION_FORMAT = dwarf-with-dsym
GCC_OPTIMIZATION_LEVEL = 0
SWIFT_OPTIMIZATION_LEVEL = -Onone

// Release.xcconfig
DEBUG_INFORMATION_FORMAT = dwarf-with-dsym
GCC_OPTIMIZATION_LEVEL = s
SWIFT_OPTIMIZATION_LEVEL = -O
SWIFT_COMPILATION_MODE = wholemodule
```

### App Store配置
- 隐私权限说明
- 音频处理能力声明
- 后台模式配置
- iCloud容器配置（可选）

---

*技术架构版本: v1.0*  
*支持iOS版本: 14.0+*  
*最后更新: 2024年*