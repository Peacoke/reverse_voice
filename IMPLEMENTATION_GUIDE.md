# Reverse Voice - SwiftUI实现指南

## 项目初始化

### 1. Xcode项目设置

#### 创建新项目
```bash
# 在Xcode中创建新项目
Project Template: iOS App
Product Name: Reverse Voice
Bundle Identifier: com.yourcompany.reversevoice
Language: Swift
Interface: SwiftUI ✓
Use Core Data: ✓
Minimum Deployment: iOS 15.0+
```

#### 项目配置
```xml
<!-- Info.plist 必需权限 -->
<key>NSMicrophoneUsageDescription</key>
<string>录制音频需要访问麦克风</string>

<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>

<key>UISupportsDocumentBrowser</key>
<true/>

<!-- SwiftUI专用配置 -->
<key>UILaunchScreen</key>
<dict>
    <key>UIImageName</key>
    <string>LaunchImage</string>
</dict>
```

### 2. 依赖管理

#### Swift Package Manager (推荐)
```swift
// 在Xcode中添加包依赖
// File -> Add Package Dependencies

// SwiftUI生态推荐包:
https://github.com/malcommac/SwiftDate.git              // 日期处理
https://github.com/kishikawakatsumi/KeychainAccess.git  // Keychain存储
https://github.com/apple/swift-algorithms.git          // 算法扩展

// 可选的第三方SwiftUI增强:
https://github.com/SwiftUIX/SwiftUIX.git               // SwiftUI扩展
```

#### 原生SwiftUI优先
```swift
// 优先使用原生SwiftUI组件
// 避免不必要的第三方依赖，保持纯SwiftUI生态
```

## SwiftUI项目结构

### SwiftUI架构文件组织
```
ReverseVoice/
├── App/
│   ├── ReverseVoiceApp.swift           # SwiftUI App入口
│   ├── ContentView.swift               # 主视图容器
│   └── Info.plist
├── Core/
│   ├── Models/
│   │   ├── AudioRecording.swift        # Core Data模型
│   │   ├── AppSettings.swift          # 应用设置模型
│   │   └── CoreDataStack.swift        # Core Data栈
│   ├── Services/
│   │   ├── AudioRecordingService.swift # 录音服务
│   │   ├── AudioPlaybackService.swift  # 播放服务
│   │   ├── AudioProcessingService.swift # 音频处理
│   │   ├── FileManagerService.swift    # 文件管理
│   │   └── SettingsManager.swift      # 设置管理
│   ├── ViewModels/
│   │   ├── RecordViewModel.swift       # 录制页面ViewModel
│   │   ├── LibraryViewModel.swift      # 音频库ViewModel
│   │   └── SettingsViewModel.swift     # 设置页面ViewModel
│   └── Extensions/
│       ├── View+Extensions.swift       # SwiftUI View扩展
│       ├── Color+Extensions.swift      # 颜色扩展
│       └── Date+Extensions.swift       # 日期扩展
├── Features/
│   ├── Record/
│   │   ├── RecordView.swift            # 录制主视图
│   │   ├── WaveformView.swift          # 波形显示视图
│   │   ├── RecordButton.swift          # 录制按钮组件
│   │   └── PlaybackControls.swift      # 播放控制组件
│   ├── Library/
│   │   ├── AudioLibraryView.swift      # 音频库主视图
│   │   ├── AudioListView.swift         # 音频列表视图
│   │   ├── AudioRowView.swift          # 音频行视图
│   │   └── AudioDetailView.swift       # 音频详情视图
│   └── Settings/
│       ├── SettingsView.swift          # 设置主视图
│       ├── SettingRowView.swift        # 设置行组件
│       └── AboutView.swift             # 关于页面
├── Components/
│   ├── CustomButton.swift              # 自定义按钮组件
│   ├── LoadingView.swift               # 加载视图
│   ├── ErrorView.swift                 # 错误视图
│   └── CustomModifiers.swift           # 自定义修饰符
├── Resources/
│   ├── Assets.xcassets                 # 资源文件
│   ├── Colors.xcassets                 # 颜色资源
│   └── Localizable.strings             # 本地化文件
└── Supporting Files/
    └── ReverseVoice.xcdatamodeld       # Core Data模型
```

## SwiftUI核心实现步骤

### Step 1: SwiftUI App入口点

#### ReverseVoiceApp.swift
```swift
import SwiftUI

@main
struct ReverseVoiceApp: App {
    // Core Data环境注入
    let persistenceController = PersistenceController.shared
    
    // 全局设置管理
    @StateObject private var settingsManager = SettingsManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environmentObject(settingsManager)
                // iOS 15+ 动态颜色支持
                .preferredColorScheme(settingsManager.appSettings.appearanceMode.colorScheme)
        }
    }
}
```

#### PersistenceController.swift (SwiftUI专用Core Data)
```swift
import CoreData

struct PersistenceController {
    static let shared = PersistenceController()
    
    static var preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // 预览数据
        let newRecording = AudioRecording(context: viewContext)
        newRecording.id = UUID()
        newRecording.title = "示例录音"
        newRecording.createdDate = Date()
        newRecording.duration = 120.0
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        
        return result
    }()
    
    let container: NSPersistentContainer
    
    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "ReverseVoice")
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        
        // SwiftUI性能优化配置
        container.persistentStoreDescriptions.first?.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        container.persistentStoreDescriptions.first?.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        
        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        }
        
        // 自动合并从父上下文的变更
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    func save() {
        let context = container.viewContext
        
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}
```

### Step 2: SwiftUI兼容的Observable服务层

#### AudioRecordingService.swift (SwiftUI Observable)
```swift
import AVFoundation
import Combine

@MainActor
class AudioRecordingService: NSObject, ObservableObject {
    // Published属性用于SwiftUI响应式更新
    @Published var isRecording = false
    @Published var audioLevel: Float = 0.0
    @Published var recordingDuration: TimeInterval = 0
    @Published var lastError: AppError?
    
    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession
    private var recordingTimer: Timer?
    private var levelTimer: Timer?
    private var recordingStartTime: Date?
    
    override init() {
        self.audioSession = AVAudioSession.sharedInstance()
        super.init()
        setupAudioSession()
    }
    
    private func setupAudioSession() {
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try audioSession.setActive(true)
        } catch {
            print("Audio session setup failed: \(error)")
        }
    }
    
    func startRecording() async throws {
        guard !isRecording else { return }
        
        // 请求麦克风权限 - SwiftUI异步处理
        let hasPermission = await requestMicrophonePermission()
        
        guard hasPermission else {
            lastError = AppError.audioPermissionDenied
            throw AppError.audioPermissionDenied
        }
        
        try await beginRecording()
    }
    
    private func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            audioSession.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    @MainActor
    private func beginRecording() async throws {
        let filename = FileManagerService.shared.generateUniqueFileName()
        let url = FileManagerService.shared.audioFileURL(for: filename)
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 2,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true
            audioRecorder?.record()
            
            isRecording = true
            recordingStartTime = Date()
            startTimers()
            
        } catch {
            lastError = AppError.recordingFailed(underlying: error)
            throw error
        }
    }
    
    func stopRecording() {
        audioRecorder?.stop()
        stopTimers()
        isRecording = false
        recordingDuration = 0
    }
    
    private func startTimers() {
        // 录制时长计时器
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self,
                      let startTime = self.recordingStartTime else { return }
                self.recordingDuration = Date().timeIntervalSince(startTime)
            }
        }
        
        // 音频级别监控定时器
        levelTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateAudioLevel()
            }
        }
    }
    
    private func stopTimers() {
        recordingTimer?.invalidate()
        levelTimer?.invalidate()
        recordingTimer = nil
        levelTimer = nil
        recordingStartTime = nil
    }
    
    @MainActor
    private func updateAudioLevel() {
        guard let recorder = audioRecorder, recorder.isRecording else { return }
        
        recorder.updateMeters()
        let level = recorder.averagePower(forChannel: 0)
        audioLevel = normalizeAudioLevel(level)
    }
    
    private func normalizeAudioLevel(_ level: Float) -> Float {
        let minDb: Float = -80
        let maxDb: Float = 0
        let normalized = (level - minDb) / (maxDb - minDb)
        return max(0, min(1, normalized))
    }
}

// MARK: - AVAudioRecorderDelegate
extension AudioRecordingService: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if flag {
                // 录制成功，触发保存
                await saveRecording(url: recorder.url)
            } else {
                lastError = AppError.recordingFailed(underlying: NSError(domain: "RecordingError", code: 0, userInfo: nil))
            }
            
            audioRecorder = nil
            stopTimers()
        }
    }
    
    @MainActor
    private func saveRecording(url: URL) async {
        // 保存录音文件信息
        do {
            let duration = try await getAudioDuration(url: url)
            
            // 这里可以通过Notification或其他方式通知UI层保存成功
            NotificationCenter.default.post(
                name: .audioRecordingSaved,
                object: nil,
                userInfo: ["url": url, "duration": duration]
            )
        } catch {
            lastError = AppError.recordingFailed(underlying: error)
        }
    }
    
    private func getAudioDuration(url: URL) async throws -> TimeInterval {
        let asset = AVAsset(url: url)
        let duration = try await asset.load(.duration)
        return CMTimeGetSeconds(duration)
    }
}

// MARK: - Notification Extension
extension Notification.Name {
    static let audioRecordingSaved = Notification.Name("AudioRecordingSaved")
}
```

### Step 3: SwiftUI音频播放服务

#### AudioPlaybackService.swift (SwiftUI Observable)
```swift
import AVFoundation
import Combine

@MainActor
class AudioPlaybackService: NSObject, ObservableObject {
    // SwiftUI状态发布
    @Published var isPlaying = false
    @Published var isPaused = false
    @Published var playbackProgress: Double = 0.0
    @Published var currentTime: TimeInterval = 0.0
    @Published var duration: TimeInterval = 0.0
    @Published var playbackMode: PlaybackMode = .normal
    @Published var lastError: AppError?
    
    enum PlaybackMode {
        case normal
        case reversed
    }
    
    private var audioPlayer: AVAudioPlayer?
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var audioFile: AVAudioFile?
    private var progressTimer: Timer?
    
    func playAudio(at url: URL, mode: PlaybackMode = .normal) async throws {
        await stopPlayback()
        
        playbackMode = mode
        
        switch mode {
        case .normal:
            try await playNormalAudio(at: url)
        case .reversed:
            try await playReversedAudio(at: url)
        }
    }
    
    private func playNormalAudio(at url: URL) async throws {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            
            duration = audioPlayer?.duration ?? 0
            currentTime = 0
            
            audioPlayer?.play()
            isPlaying = true
            isPaused = false
            
            startProgressTimer()
            
        } catch {
            lastError = AppError.playbackFailed(underlying: error)
            throw error
        }
    }
    
    private func playReversedAudio(at url: URL) async throws {
        do {
            audioEngine = AVAudioEngine()
            playerNode = AVAudioPlayerNode()
            
            guard let engine = audioEngine,
                  let player = playerNode else { return }
            
            audioFile = try AVAudioFile(forReading: url)
            guard let file = audioFile else { return }
            
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: file.processingFormat)
            
            // 异步创建反转音频buffer
            let buffer = await createReversedBuffer(from: file)
            
            try engine.start()
            
            duration = TimeInterval(file.length) / file.fileFormat.sampleRate
            currentTime = 0
            
            player.scheduleBuffer(buffer, at: nil, options: []) { [weak self] in
                Task { @MainActor in
                    self?.handlePlaybackCompletion()
                }
            }
            
            player.play()
            isPlaying = true
            isPaused = false
            
            startProgressTimer()
            
        } catch {
            lastError = AppError.playbackFailed(underlying: error)
            throw error
        }
    }
    
    private func createReversedBuffer(from file: AVAudioFile) async -> AVAudioPCMBuffer {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let frameCount = AVAudioFrameCount(file.length)
                guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
                    fatalError("Cannot create buffer")
                }
                
                do {
                    try file.read(into: buffer)
                    self.reverseAudioBuffer(buffer)
                    continuation.resume(returning: buffer)
                } catch {
                    print("Error reading audio file: \(error)")
                    continuation.resume(returning: buffer)
                }
            }
        }
    }
    
    private func reverseAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        guard let floatChannelData = buffer.floatChannelData else { return }
        
        let frameLength = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        
        for channel in 0..<channelCount {
            let channelData = floatChannelData[channel]
            
            // 反转音频采样点
            for i in 0..<(frameLength / 2) {
                let temp = channelData[i]
                channelData[i] = channelData[frameLength - 1 - i]
                channelData[frameLength - 1 - i] = temp
            }
        }
    }
    
    func stopPlayback() async {
        audioPlayer?.stop()
        audioPlayer = nil
        
        audioEngine?.stop()
        playerNode?.stop()
        audioEngine = nil
        playerNode = nil
        audioFile = nil
        
        stopProgressTimer()
        
        isPlaying = false
        isPaused = false
        currentTime = 0
        playbackProgress = 0.0
    }
    
    func pausePlayback() {
        guard isPlaying && !isPaused else { return }
        
        if let player = audioPlayer {
            player.pause()
        } else if let playerNode = playerNode {
            playerNode.pause()
        }
        
        isPaused = true
        isPlaying = false
        stopProgressTimer()
    }
    
    func resumePlayback() {
        guard !isPlaying && isPaused else { return }
        
        if let player = audioPlayer {
            player.play()
        } else if let playerNode = playerNode {
            playerNode.play()
        }
        
        isPaused = false
        isPlaying = true
        startProgressTimer()
    }
    
    func seek(to time: TimeInterval) {
        guard let player = audioPlayer else { return }
        
        player.currentTime = time
        currentTime = time
        playbackProgress = duration > 0 ? time / duration : 0
    }
    
    private func startProgressTimer() {
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateProgress()
            }
        }
    }
    
    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }
    
    @MainActor
    private func updateProgress() {
        if let player = audioPlayer {
            currentTime = player.currentTime
            playbackProgress = duration > 0 ? currentTime / duration : 0
        }
        // 注意：反转播放的进度计算需要特殊处理，这里简化处理
    }
    
    @MainActor
    private func handlePlaybackCompletion() {
        isPlaying = false
        isPaused = false
        currentTime = 0
        playbackProgress = 0
        stopProgressTimer()
    }
}

// MARK: - AVAudioPlayerDelegate
extension AudioPlaybackService: AVAudioPlayerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in
            handlePlaybackCompletion()
        }
    }
    
    nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        Task { @MainActor in
            if let error = error {
                lastError = AppError.playbackFailed(underlying: error)
            }
            handlePlaybackCompletion()
        }
    }
}
```

### Step 4: SwiftUI主界面实现

#### ContentView.swift (主容器视图)
```swift
import SwiftUI

struct ContentView: View {
    @StateObject private var recordingService = AudioRecordingService()
    @StateObject private var playbackService = AudioPlaybackService()
    
    var body: some View {
        TabView {
            RecordView()
                .tabItem {
                    Label("录制", systemImage: "mic.circle.fill")
                }
            
            AudioLibraryView()
                .tabItem {
                    Label("音频库", systemImage: "folder.circle.fill")
                }
            
            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gearshape.circle.fill")
                }
        }
        .environmentObject(recordingService)
        .environmentObject(playbackService)
        // iOS 15+ 原生Tab样式
        .tint(.blue)
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
```

#### RecordView.swift (录制主界面)
```swift
import SwiftUI

struct RecordView: View {
    @EnvironmentObject private var recordingService: AudioRecordingService
    @EnvironmentObject private var playbackService: AudioPlaybackService
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var currentRecordingURL: URL?
    @State private var showingPlaybackControls = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Spacer()
                
                // 波形显示区域
                WaveformView(audioLevel: recordingService.audioLevel, isRecording: recordingService.isRecording)
                    .frame(height: 120)
                    .padding(.horizontal, 20)
                
                // 录制时长显示
                Text(formattedDuration(recordingService.recordingDuration))
                    .font(.system(.title2, design: .monospaced, weight: .medium))
                    .foregroundColor(.primary)
                
                Spacer()
                
                // 录制按钮
                RecordButton(
                    isRecording: recordingService.isRecording,
                    action: toggleRecording
                )
                
                Spacer()
                
                // 播放控制区域（录制完成后显示）
                if showingPlaybackControls {
                    PlaybackControls(
                        playbackService: playbackService,
                        recordingURL: currentRecordingURL
                    )
                    .transition(.opacity.combined(with: .scale))
                }
                
                Spacer()
            }
            .navigationTitle("录制")
            .navigationBarTitleDisplayMode(.large)
            .alert("错误", isPresented: $showingError) {
                Button("确定") { }
            } message: {
                Text(errorMessage)
            }
            .onReceive(NotificationCenter.default.publisher(for: .audioRecordingSaved)) { notification in
                if let url = notification.userInfo?["url"] as? URL,
                   let duration = notification.userInfo?["duration"] as? TimeInterval {
                    handleRecordingSaved(url: url, duration: duration)
                }
            }
            .onChange(of: recordingService.lastError) { error in
                if let error = error {
                    showError(error.localizedDescription)
                }
            }
        }
    }
    
    private func toggleRecording() {
        Task {
            if recordingService.isRecording {
                recordingService.stopRecording()
            } else {
                do {
                    try await recordingService.startRecording()
                } catch {
                    showError(error.localizedDescription)
                }
            }
        }
    }
    
    private func handleRecordingSaved(url: URL, duration: TimeInterval) {
        currentRecordingURL = url
        
        // 保存到Core Data
        saveRecordingToDatabase(url: url, duration: duration)
        
        // 显示播放控件
        withAnimation(.easeInOut(duration: 0.3)) {
            showingPlaybackControls = true
        }
    }
    
    private func saveRecordingToDatabase(url: URL, duration: TimeInterval) {
        let recording = AudioRecording(context: viewContext)
        recording.id = UUID()
        recording.title = "录音 \(DateFormatter.displayFormatter.string(from: Date()))"
        recording.originalFileName = url.lastPathComponent
        recording.createdDate = Date()
        recording.duration = duration
        recording.fileSize = fileSize(at: url)
        
        do {
            try viewContext.save()
        } catch {
            print("Failed to save recording: \(error)")
        }
    }
    
    private func fileSize(at url: URL) -> Int64 {
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return attributes[.size] as? Int64 ?? 0
        } catch {
            return 0
        }
    }
    
    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
    }
    
    private func formattedDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Date Formatter Extension
extension DateFormatter {
    static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter
    }()
}

#Preview {
    RecordView()
        .environmentObject(AudioRecordingService())
        .environmentObject(AudioPlaybackService())
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
### Step 5: SwiftUI自定义组件

#### WaveformView.swift (SwiftUI波形视图)
```swift
import SwiftUI

struct WaveformView: View {
    let audioLevel: Float
    let isRecording: Bool
    
    @State private var audioLevels: [Float] = []
    private let maxLevels = 50
    
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                drawWaveform(context: context, size: size)
            }
            .onReceive(Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()) { _ in
                if isRecording {
                    addAudioLevel(audioLevel)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    private func addAudioLevel(_ level: Float) {
        let normalizedLevel = max(0, min(1, level))
        audioLevels.append(normalizedLevel)
        
        if audioLevels.count > maxLevels {
            audioLevels.removeFirst()
        }
    }
    
    private func drawWaveform(context: GraphicsContext, size: CGSize) {
        guard !audioLevels.isEmpty else { return }
        
        let barWidth = size.width / CGFloat(maxLevels)
        let centerY = size.height / 2
        let maxBarHeight = size.height * 0.4
        
        for (index, level) in audioLevels.enumerated() {
            let x = CGFloat(index) * barWidth
            let barHeight = CGFloat(level) * maxBarHeight
            
            let rect = CGRect(
                x: x,
                y: centerY - barHeight,
                width: barWidth - 2,
                height: barHeight * 2
            )
            
            // 使用渐变色绘制
            let gradient = Gradient(colors: [
                .blue.opacity(0.8),
                .blue.opacity(0.4)
            ])
            
            context.fill(
                Path(roundedRect: rect, cornerRadius: 2),
                with: .linearGradient(
                    gradient,
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.minX, y: rect.maxY)
                )
            )
        }
    }
}

#Preview {
    WaveformView(audioLevel: 0.5, isRecording: true)
        .frame(height: 120)
        .padding()
}
```

#### RecordButton.swift (SwiftUI录制按钮)
```swift
import SwiftUI

struct RecordButton: View {
    let isRecording: Bool
    let action: () -> Void
    
    @State private var pulseAmount: CGFloat = 1.0
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // 脉动背景（录制时显示）
                if isRecording {
                    Circle()
                        .fill(Color.red.opacity(0.3))
                        .scaleEffect(pulseAmount)
                        .animation(
                            .easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true),
                            value: pulseAmount
                        )
                }
                
                // 主按钮
                Circle()
                    .fill(isRecording ? Color.red : Color.gray.opacity(0.3))
                    .frame(width: 80, height: 80)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 4)
                    )
                    .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                
                // 录制图标
                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isRecording ? 1.1 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isRecording)
        .onAppear {
            if isRecording {
                pulseAmount = 1.2
            }
        }
        .onChange(of: isRecording) { recording in
            if recording {
                pulseAmount = 1.2
            } else {
                pulseAmount = 1.0
            }
        }
    }
}

#Preview {
    VStack(spacing: 30) {
        RecordButton(isRecording: false) {}
        RecordButton(isRecording: true) {}
    }
    .padding()
}
```

#### PlaybackControls.swift (播放控制组件)
```swift
import SwiftUI

struct PlaybackControls: View {
    @ObservedObject var playbackService: AudioPlaybackService
    let recordingURL: URL?
    
    @State private var playbackMode: AudioPlaybackService.PlaybackMode = .normal
    
    var body: some View {
        VStack(spacing: 20) {
            // 播放模式选择
            Picker("播放模式", selection: $playbackMode) {
                Text("原始").tag(AudioPlaybackService.PlaybackMode.normal)
                Text("反转").tag(AudioPlaybackService.PlaybackMode.reversed)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal)
            
            // 播放进度条
            VStack(spacing: 8) {
                ProgressView(value: playbackService.playbackProgress)
                    .tint(.blue)
                
                HStack {
                    Text(formatTime(playbackService.currentTime))
                    Spacer()
                    Text(formatTime(playbackService.duration))
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            // 播放控制按钮
            HStack(spacing: 40) {
                Button(action: stopPlayback) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .disabled(!playbackService.isPlaying && !playbackService.isPaused)
                
                Button(action: togglePlayback) {
                    Image(systemName: playbackService.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                }
                .disabled(recordingURL == nil)
                
                Button(action: shareRecording) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .disabled(recordingURL == nil)
            }
        }
        .padding(.vertical)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.systemGroupedBackground))
        )
        .padding(.horizontal)
    }
    
    private func togglePlayback() {
        guard let url = recordingURL else { return }
        
        Task {
            if playbackService.isPlaying {
                playbackService.pausePlayback()
            } else if playbackService.isPaused {
                playbackService.resumePlayback()
            } else {
                do {
                    try await playbackService.playAudio(at: url, mode: playbackMode)
                } catch {
                    print("Playback failed: \(error)")
                }
            }
        }
    }
    
    private func stopPlayback() {
        Task {
            await playbackService.stopPlayback()
        }
    }
    
    private func shareRecording() {
        guard let url = recordingURL else { return }
        
        let activityViewController = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            window.rootViewController?.present(activityViewController, animated: true)
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    PlaybackControls(
        playbackService: AudioPlaybackService(),
        recordingURL: nil
    )
    .padding()
}
```

#### AudioLibraryView.swift (音频库视图)
```swift
import SwiftUI
import CoreData

struct AudioLibraryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var playbackService: AudioPlaybackService
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \AudioRecording.createdDate, ascending: false)],
        animation: .default)
    private var recordings: FetchedResults<AudioRecording>
    
    @State private var searchText = ""
    @State private var showingDeleteAlert = false
    @State private var recordingToDelete: AudioRecording?
    
    var filteredRecordings: [AudioRecording] {
        if searchText.isEmpty {
            return Array(recordings)
        } else {
            return recordings.filter { recording in
                recording.title?.localizedCaseInsensitiveContains(searchText) ?? false
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredRecordings, id: \.self) { recording in
                    AudioRowView(recording: recording)
                        .environmentObject(playbackService)
                }
                .onDelete(perform: deleteRecordings)
            }
            .searchable(text: $searchText, prompt: "搜索录音")
            .navigationTitle("音频库")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .alert("删除录音", isPresented: $showingDeleteAlert) {
                Button("删除", role: .destructive) {
                    if let recording = recordingToDelete {
                        deleteRecording(recording)
                    }
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("确定要删除这个录音吗？此操作不可撤销。")
            }
        }
    }
    
    private func deleteRecordings(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                let recording = filteredRecordings[index]
                deleteRecording(recording)
            }
        }
    }
    
    private func deleteRecording(_ recording: AudioRecording) {
        // 删除音频文件
        if let fileName = recording.originalFileName {
            let url = FileManagerService.shared.audioFileURL(for: fileName)
            try? FileManager.default.removeItem(at: url)
        }
        
        // 删除Core Data记录
        viewContext.delete(recording)
        
        do {
            try viewContext.save()
        } catch {
            print("Failed to delete recording: \(error)")
        }
    }
}

#Preview {
    AudioLibraryView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .environmentObject(AudioPlaybackService())
}
```

#### AudioRowView.swift (音频行视图)
```swift
import SwiftUI

struct AudioRowView: View {
    let recording: AudioRecording
    @EnvironmentObject private var playbackService: AudioPlaybackService
    
    @State private var showingDetail = false
    @State private var isCurrentlyPlaying = false
    
    var body: some View {
        HStack {
            // 音频图标
            Image(systemName: "waveform")
                .font(.title2)
                .foregroundColor(.blue)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(recording.title ?? "未命名录音")
                    .font(.headline)
                    .lineLimit(1)
                
                HStack {
                    Text(recording.createdDate?.formatted(date: .abbreviated, time: .shortened) ?? "")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(formatDuration(recording.duration))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // 播放按钮
            Button(action: togglePlayback) {
                Image(systemName: isCurrentlyPlaying && playbackService.isPlaying ? "pause.circle" : "play.circle")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            showingDetail = true
        }
        .sheet(isPresented: $showingDetail) {
            AudioDetailView(recording: recording)
                .environmentObject(playbackService)
        }
        .onReceive(playbackService.$isPlaying) { playing in
            // 这里可以添加逻辑来检查当前播放的是否是这个录音
            // 简化处理，实际项目中需要更精确的状态管理
        }
    }
    
    private func togglePlayback() {
        guard let fileName = recording.originalFileName else { return }
        let url = FileManagerService.shared.audioFileURL(for: fileName)
        
        Task {
            if isCurrentlyPlaying && playbackService.isPlaying {
                playbackService.pausePlayback()
            } else {
                do {
                    try await playbackService.playAudio(at: url, mode: .normal)
                    isCurrentlyPlaying = true
                } catch {
                    print("Failed to play audio: \(error)")
                }
            }
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

#Preview {
    List {
        AudioRowView(recording: {
            let recording = AudioRecording(context: PersistenceController.preview.container.viewContext)
            recording.title = "示例录音"
            recording.createdDate = Date()
            recording.duration = 125.0
            return recording
        }())
    }
    .environmentObject(AudioPlaybackService())
}
```

## SwiftUI高级功能实现

### 设置管理 (SwiftUI版本)
```swift
// SettingsManager.swift (SwiftUI Observable)
import SwiftUI
import Combine

@MainActor
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    @Published var appSettings = AppSettings() {
        didSet {
            saveSettings()
        }
    }
    
    private let userDefaults = UserDefaults.standard
    private let settingsKey = "AppSettings"
    
    init() {
        loadSettings()
    }
    
    private func loadSettings() {
        if let data = userDefaults.data(forKey: settingsKey),
           let settings = try? JSONDecoder().decode(AppSettings.self, from: data) {
            appSettings = settings
        }
    }
    
    private func saveSettings() {
        if let data = try? JSONEncoder().encode(appSettings) {
            userDefaults.set(data, forKey: settingsKey)
        }
    }
}

// AppSettings.swift (SwiftUI适配)
struct AppSettings: Codable {
    var recordingQuality: RecordingQuality = .standard
    var exportFormat: ExportFormat = .aac
    var autoSave: Bool = true
    var appearanceMode: AppearanceMode = .system
    var waveformStyle: WaveformStyle = .bars
    var enableiCloudSync: Bool = false
    var enableHapticFeedback: Bool = true
    
    enum RecordingQuality: String, CaseIterable, Codable {
        case low = "Low"
        case standard = "Standard"
        case high = "High"
        
        var sampleRate: Double {
            switch self {
            case .low: return 22050
            case .standard: return 44100
            case .high: return 48000
            }
        }
        
        var displayName: String { rawValue }
    }
    
    enum ExportFormat: String, CaseIterable, Codable {
        case aac = "AAC"
        case mp3 = "MP3"
        case wav = "WAV"
        
        var fileExtension: String {
            switch self {
            case .aac: return "m4a"
            case .mp3: return "mp3"
            case .wav: return "wav"
            }
        }
        
        var displayName: String { rawValue }
    }
    
    enum AppearanceMode: String, CaseIterable, Codable {
        case system = "System"
        case light = "Light"
        case dark = "Dark"
        
        var colorScheme: ColorScheme? {
            switch self {
            case .system: return nil
            case .light: return .light
            case .dark: return .dark
            }
        }
        
        var displayName: String { rawValue }
    }
    
    enum WaveformStyle: String, CaseIterable, Codable {
        case line = "Line"
        case bars = "Bars"
        case dots = "Dots"
        
        var displayName: String { rawValue }
    }
}
```

### SwiftUI设置界面
```swift
// SettingsView.swift
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settingsManager: SettingsManager
    
    var body: some View {
        NavigationStack {
            Form {
                // 音频设置
                Section("音频设置") {
                    Picker("录音质量", selection: $settingsManager.appSettings.recordingQuality) {
                        ForEach(AppSettings.RecordingQuality.allCases, id: \.self) { quality in
                            Text(quality.displayName).tag(quality)
                        }
                    }
                    
                    Picker("导出格式", selection: $settingsManager.appSettings.exportFormat) {
                        ForEach(AppSettings.ExportFormat.allCases, id: \.self) { format in
                            Text(format.displayName).tag(format)
                        }
                    }
                    
                    Toggle("自动保存", isOn: $settingsManager.appSettings.autoSave)
                }
                
                // 界面设置
                Section("界面设置") {
                    Picker("外观模式", selection: $settingsManager.appSettings.appearanceMode) {
                        ForEach(AppSettings.AppearanceMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    
                    Picker("波形样式", selection: $settingsManager.appSettings.waveformStyle) {
                        ForEach(AppSettings.WaveformStyle.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    
                    Toggle("触觉反馈", isOn: $settingsManager.appSettings.enableHapticFeedback)
                }
                
                // 其他设置
                Section("其他") {
                    Toggle("iCloud同步", isOn: $settingsManager.appSettings.enableiCloudSync)
                    
                    NavigationLink("关于应用") {
                        AboutView()
                    }
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// AboutView.swift
struct AboutView: View {
    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.blue)
                    
                    VStack(alignment: .leading) {
                        Text("Reverse Voice")
                            .font(.title2)
                            .bold()
                        
                        Text("版本 1.0.0")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding(.vertical, 8)
            }
            
            Section("功能") {
                Label("录制高质量音频", systemImage: "mic.fill")
                Label("播放反转音频", systemImage: "backward.fill")
                Label("多格式导出", systemImage: "square.and.arrow.up")
                Label("音频库管理", systemImage: "folder.fill")
            }
            
            Section("支持") {
                Link("用户反馈", destination: URL(string: "mailto:support@reversevoice.com")!)
                Link("隐私政策", destination: URL(string: "https://reversevoice.com/privacy")!)
            }
        }
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsView()
        .environmentObject(SettingsManager())
}
```

### SwiftUI性能优化
```swift
// View+Extensions.swift
import SwiftUI

extension View {
    // 自定义修饰符用于性能优化
    func optimizedAnimation() -> some View {
        self.animation(.easeInOut(duration: 0.2), value: UUID())
    }
    
    // 条件修饰符
    @ViewBuilder
    func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
    
    // 触觉反馈修饰符
    func hapticFeedback(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) -> some View {
        self.onTapGesture {
            let impactFeedback = UIImpactFeedbackGenerator(style: style)
            impactFeedback.impactOccurred()
        }
    }
}

// Color+Extensions.swift
import SwiftUI

extension Color {
    static let recordingRed = Color(red: 1.0, green: 0.23, blue: 0.19)
    static let waveformBlue = Color(red: 0.0, green: 0.48, blue: 1.0)
    
    // 动态颜色支持
    static func dynamicColor(light: Color, dark: Color) -> Color {
        return Color(UIColor { traitCollection in
            switch traitCollection.userInterfaceStyle {
            case .dark:
                return UIColor(dark)
            default:
                return UIColor(light)
            }
        })
    }
}
```

## SwiftUI测试实现

### SwiftUI单元测试
```swift
// AudioRecordingServiceTests.swift
import XCTest
import Combine
@testable import ReverseVoice

@MainActor
class AudioRecordingServiceTests: XCTestCase {
    var recordingService: AudioRecordingService!
    var cancellables: Set<AnyCancellable>!
    
    override func setUp() async throws {
        recordingService = AudioRecordingService()
        cancellables = Set<AnyCancellable>()
    }
    
    override func tearDown() async throws {
        recordingService = nil
        cancellables = nil
    }
    
    func testInitialState() {
        XCTAssertFalse(recordingService.isRecording)
        XCTAssertEqual(recordingService.audioLevel, 0.0)
        XCTAssertEqual(recordingService.recordingDuration, 0.0)
        XCTAssertNil(recordingService.lastError)
    }
    
    func testAudioLevelNormalization() {
        let service = AudioRecordingService()
        
        // 测试音频级别标准化
        let testLevel: Float = -20.0 // dB
        let normalized = service.normalizeAudioLevel(testLevel)
        
        XCTAssertTrue(normalized >= 0.0 && normalized <= 1.0)
    }
    
    func testPublishedProperties() {
        let expectation = expectation(description: "Published properties update")
        
        recordingService.$isRecording
            .sink { isRecording in
                // 测试Published属性是否正常工作
                expectation.fulfill()
            }
            .store(in: &cancellables)
        
        wait(for: [expectation], timeout: 1.0)
    }
}
```

### SwiftUI UI测试
```swift
// ReverseVoiceUITests.swift
import XCTest

final class ReverseVoiceUITests: XCTestCase {
    var app: XCUIApplication!
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launch()
    }
    
    func testRecordingWorkflow() throws {
        // 测试录制工作流程
        let recordButton = app.buttons["recordButton"]
        XCTAssertTrue(recordButton.exists)
        
        // 点击开始录制
        recordButton.tap()
        
        // 等待录制开始
        let recordingIndicator = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '00:'"))
        XCTAssertTrue(recordingIndicator.element.waitForExistence(timeout: 2.0))
        
        // 停止录制
        recordButton.tap()
        
        // 验证音频库中有新录音
        app.tabBars.buttons["音频库"].tap()
        
        let audioList = app.tables.firstMatch
        XCTAssertTrue(audioList.exists)
        XCTAssertTrue(audioList.cells.count > 0)
    }
    
    func testPlaybackControls() throws {
        // 导航到音频库
        app.tabBars.buttons["音频库"].tap()
        
        // 如果有录音，点击播放
        if app.tables.cells.count > 0 {
            let firstCell = app.tables.cells.firstMatch
            let playButton = firstCell.buttons["play.circle"]
            
            if playButton.exists {
                playButton.tap()
                
                // 验证播放按钮变为暂停
                let pauseButton = firstCell.buttons["pause.circle"]
                XCTAssertTrue(pauseButton.waitForExistence(timeout: 2.0))
            }
        }
    }
    
    func testSettingsNavigation() throws {
        // 导航到设置页面
        app.tabBars.buttons["设置"].tap()
        
        // 验证设置选项存在
        XCTAssertTrue(app.staticTexts["音频设置"].exists)
        XCTAssertTrue(app.staticTexts["界面设置"].exists)
        
        // 测试外观模式切换
        let appearancePicker = app.buttons["System"]
        if appearancePicker.exists {
            appearancePicker.tap()
            XCTAssertTrue(app.buttons["Light"].exists)
            XCTAssertTrue(app.buttons["Dark"].exists)
        }
    }
}
```

## SwiftUI部署准备

### 性能优化清单
- [x] 使用`@MainActor`确保UI更新在主线程
- [x] 使用`@Published`属性进行响应式更新
- [x] 实现了`ObservableObject`协议的服务层
- [x] 使用`async/await`进行异步操作
- [x] 合理使用`@State`和`@StateObject`管理状态
- [x] 实现了SwiftUI预览(`#Preview`)用于开发调试
- [x] 使用原生SwiftUI组件减少依赖

### SwiftUI特有优势
1. **声明式UI**: 代码更简洁，逻辑更清晰
2. **实时预览**: 开发效率大幅提升
3. **原生性能**: 接近UIKit的性能表现
4. **跨平台**: 代码可复用到macOS、iPadOS
5. **现代化**: 支持最新iOS特性和设计语言
6. **类型安全**: 编译时错误检查，运行时更稳定

### App Store发布配置
```swift
// Release.xcconfig (SwiftUI优化版)
SWIFT_OPTIMIZATION_LEVEL = -O
SWIFT_COMPILATION_MODE = wholemodule
DEBUG_INFORMATION_FORMAT = dwarf-with-dsym
ENABLE_BITCODE = NO
SWIFT_ACTIVE_COMPILATION_CONDITIONS = RELEASE

// SwiftUI特定优化
ENABLE_PREVIEWS = NO
SWIFT_DISABLE_SAFETY_CHECKS = YES
```

---

# SwiftUI实现总结

## 主要改进点

### 1. 现代化架构
- **SwiftUI + MVVM**: 采用声明式UI和响应式编程
- **ObservableObject**: 服务层使用`@Published`属性进行状态管理
- **async/await**: 异步操作使用现代Swift并发模型
- **MainActor**: 确保UI更新在主线程执行

### 2. 开发效率提升
- **实时预览**: 使用`#Preview`进行快速原型开发
- **类型安全**: 编译时错误检查
- **代码简洁**: 声明式UI减少样板代码
- **组件复用**: 模块化的SwiftUI组件

### 3. 性能优化
- **原生性能**: 接近UIKit性能表现
- **智能更新**: SwiftUI自动优化视图更新
- **内存管理**: 自动ARC管理，减少内存泄漏
- **Canvas绘制**: 高效的波形绘制实现

### 4. 用户体验
- **流畅动画**: 原生动画系统支持
- **暗黑模式**: 完整的外观模式支持
- **触觉反馈**: 系统级触觉反馈集成
- **无障碍**: 内置VoiceOver支持

### 5. 可维护性
- **清晰架构**: 分离的View、ViewModel和Service层
- **测试友好**: 依赖注入和模拟数据支持
- **文档完整**: 详细的代码注释和预览
- **跨平台**: 代码可扩展到macOS和iPadOS

## 技术栈对比

| 特性 | UIKit版本 | SwiftUI版本 |
|------|-----------|-------------|
| 开发速度 | 中等 | 快速 |
| 代码量 | 多 | 少 |
| 学习曲线 | 陡峭 | 相对平缓 |
| 性能 | 优秀 | 接近优秀 |
| 调试 | 成熟工具 | 预览+调试 |
| 兼容性 | iOS 13+ | iOS 15+ |
| 跨平台 | 仅iOS | iOS/macOS/watchOS |

## 推荐使用SwiftUI的原因

1. **未来趋势**: Apple重点推进的UI框架
2. **开发效率**: 显著减少开发时间
3. **维护成本**: 代码更易读和维护
4. **现代特性**: 支持最新iOS功能
5. **生态系统**: 与Apple生态深度集成

---

*SwiftUI实现指南版本: v2.0*  
*适用于: iOS 15.0+, Xcode 14+*  
*最后更新: 2024年*

