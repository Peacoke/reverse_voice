import AVFoundation
import Combine

@MainActor
class AudioPlaybackService: NSObject, ObservableObject {
    @Published var isPlaying = false
    @Published var isPaused = false
    @Published var playbackProgress: Double = 0.0
    @Published var currentTime: TimeInterval = 0.0
    @Published var duration: TimeInterval = 0.0
    @Published var playbackMode: PlaybackMode = .normal
    @Published var lastError: AppError?
    @Published var volume: Float = 0.8
    
    enum PlaybackMode {
        case normal
        case reversed
    }
    
    private var audioPlayer: AVAudioPlayer?
    private var audioEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var audioFile: AVAudioFile?
    private var progressTimer: Timer?
    private var playbackStartTime: Date?
    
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
            audioPlayer?.volume = volume
            
            duration = audioPlayer?.duration ?? 0
            currentTime = 0
            
            audioPlayer?.play()
            isPlaying = true
            isPaused = false
            playbackStartTime = Date()
            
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
            playbackStartTime = Date()
            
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
        playbackStartTime = nil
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
    
    func setVolume(_ newVolume: Float) {
        volume = max(0, min(1, newVolume))
        audioPlayer?.volume = volume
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
        } else if let playerNode = playerNode, isPlaying, let startTime = playbackStartTime {
            // For reversed playback, estimate progress based on elapsed time
            let elapsedTime = Date().timeIntervalSince(startTime)
            currentTime = min(elapsedTime, duration)
            playbackProgress = duration > 0 ? currentTime / duration : 0
        }
    }
    
    @MainActor
    private func handlePlaybackCompletion() {
        isPlaying = false
        isPaused = false
        currentTime = 0
        playbackProgress = 0
        playbackStartTime = nil
        stopProgressTimer()
    }
}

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