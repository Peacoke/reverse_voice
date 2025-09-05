import AVFoundation
import Combine

enum AppError: LocalizedError, Equatable {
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
    
    static func == (lhs: AppError, rhs: AppError) -> Bool {
        switch (lhs, rhs) {
        case (.audioPermissionDenied, .audioPermissionDenied):
            return true
        case (.recordingFailed, .recordingFailed):
            return true
        case (.playbackFailed, .playbackFailed):
            return true
        case (.fileNotFound(let lhsPath), .fileNotFound(let rhsPath)):
            return lhsPath == rhsPath
        case (.exportFailed, .exportFailed):
            return true
        case (.insufficientStorage, .insufficientStorage):
            return true
        case (.processingTimeout, .processingTimeout):
            return true
        default:
            return false
        }
    }
}

@MainActor
class AudioRecordingService: NSObject, ObservableObject {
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
        audioLevel = 0.0  // Reset audio level when stopping
    }
    
    private func startTimers() {
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self,
                      let startTime = self.recordingStartTime else { return }
                self.recordingDuration = Date().timeIntervalSince(startTime)
            }
        }
        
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
        guard let recorder = audioRecorder, recorder.isRecording else { 
            audioLevel = 0.0
            return 
        }
        
        recorder.updateMeters()
        let averagePower = recorder.averagePower(forChannel: 0)
        let peakPower = recorder.peakPower(forChannel: 0)
        
        // Use peak power for more responsive waveform
        let level = max(averagePower, peakPower * 0.8)
        audioLevel = normalizeAudioLevel(level)
    }
    
    func normalizeAudioLevel(_ level: Float) -> Float {
        // Adjust range for better sensitivity
        let minDb: Float = -60  // Changed from -80 for better sensitivity
        let maxDb: Float = -10  // Changed from 0 to avoid distortion
        
        let clamped = max(minDb, min(maxDb, level))
        let normalized = (clamped - minDb) / (maxDb - minDb)
        
        // Apply slight curve for better visual representation
        let curved = pow(normalized, 0.7)
        
        return max(0, min(1, curved))
    }
}

extension AudioRecordingService: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if flag {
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
        do {
            let duration = try await getAudioDuration(url: url)
            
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

extension Notification.Name {
    static let audioRecordingSaved = Notification.Name("AudioRecordingSaved")
}