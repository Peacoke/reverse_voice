import SwiftUI

struct RecordView: View {
    @EnvironmentObject private var recordingService: AudioRecordingService
    @EnvironmentObject private var playbackService: AudioPlaybackService
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var currentRecordingURL: URL?
    @State private var showingSettings = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var totalDuration: TimeInterval = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                Spacer(minLength: 40)
                
                // Waveform Display
                waveformSection
                
                Spacer(minLength: 60)
                
                // Record Button
                recordButtonSection
                
                Spacer(minLength: 40)
                
                // Playback Controls (includes volume control)
                if currentRecordingURL != nil {
                    playbackControlsSection
                        // Disable complex transitions and animations
                        // .transition(.asymmetric(
                        //     insertion: .scale.combined(with: .opacity).combined(with: .move(edge: .bottom)),
                        //     removal: .scale.combined(with: .opacity).combined(with: .move(edge: .bottom))
                        // ))
                        // .animation(.spring(response: 0.6, dampingFraction: 0.8), value: currentRecordingURL != nil)
                }
                
                Spacer(minLength: 40)
            }
            .padding(.horizontal, 20)
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
        }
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
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Spacer()
            
            // App Title
            VStack(spacing: 4) {
                Text("Reverse Voice")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Text("Audio Recorder & Reverser")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Settings Button
            Button(action: { showingSettings = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
    }
    
    // MARK: - Waveform Section
    private var waveformSection: some View {
        VStack(spacing: 20) {
            // Waveform Display
            WaveformView(
                audioLevel: recordingService.audioLevel,
                isRecording: recordingService.isRecording,
                style: .bars
            )
            .frame(height: 200)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.systemGray4), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 10)
            
            // Time Display
            timeDisplayView
        }
    }
    
    private var timeDisplayView: some View {
        HStack {
            // Current Time (Recording or Playback)
            HStack(spacing: 4) {
                Image(systemName: playbackService.isPlaying ? "play.fill" : "clock")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
                
                Text(formatDuration(playbackService.isPlaying ? playbackService.currentTime : recordingService.recordingDuration))
                    .font(.system(.title3, design: .monospaced))
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            
            Spacer()
            
            // Total Duration
            Text(formatDuration(totalDuration))
                .font(.system(.title3, design: .monospaced))
                .fontWeight(.medium)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 20)
    }
    
    // MARK: - Record Button Section
    private var recordButtonSection: some View {
        VStack(spacing: 16) {
            RecordButton(
                isRecording: recordingService.isRecording,
                action: toggleRecording
            )
            
            if !recordingService.isRecording && currentRecordingURL == nil {
                Text("Record audio to enable playback")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
    
    // MARK: - Playback Controls Section
    private var playbackControlsSection: some View {
        VStack(spacing: 32) {
            HStack(spacing: 16) {
                // Normal Play Button
                PlaybackModeButton(
                    title: "Normal Play",
                    isSelected: playbackService.playbackMode == .normal && !playbackService.isPlaying,
                    isActive: playbackService.playbackMode == .normal && playbackService.isPlaying,
                    action: {
                        playAudio(mode: .normal)
                    }
                )
                
                // Reverse Play Button
                PlaybackModeButton(
                    title: "Reverse Play",
                    isSelected: playbackService.playbackMode == .reversed && !playbackService.isPlaying,
                    isActive: playbackService.playbackMode == .reversed && playbackService.isPlaying,
                    isReverse: true,
                    action: {
                        playAudio(mode: .reversed)
                    }
                )
            }
            .padding(.horizontal, 8)
            
            // Volume Control with proper spacing
            volumeControlSection
        }
    }
    
    // MARK: - Volume Control Section
    private var volumeControlSection: some View {
        HStack(spacing: 16) {
            Image(systemName: playbackService.volume > 0.5 ? "speaker.2.fill" : playbackService.volume > 0.0 ? "speaker.1.fill" : "speaker.slash.fill")
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 24)
            
            Slider(
                value: Binding(
                    get: { playbackService.volume },
                    set: { newValue in
                        playbackService.setVolume(newValue)
                        // Haptic feedback for volume changes
                        let selectionFeedback = UISelectionFeedbackGenerator()
                        selectionFeedback.selectionChanged()
                    }
                ),
                in: 0...1
            )
            .tint(.mint)
            .accentColor(.mint)
            
            Text("\(Int(playbackService.volume * 100))")
                .font(.system(.body, design: .monospaced))
                .fontWeight(.medium)
                .foregroundColor(.secondary)
                .frame(width: 32, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(.systemGray5), lineWidth: 0.5)
                )
        )
        .padding(.horizontal, 8)
    }
    
    // MARK: - Actions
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
    
    private func playAudio(mode: AudioPlaybackService.PlaybackMode) {
        guard let url = currentRecordingURL else { return }
        
        Task {
            if playbackService.isPlaying && playbackService.playbackMode == mode {
                playbackService.pausePlayback()
            } else {
                do {
                    try await playbackService.playAudio(at: url, mode: mode)
                } catch {
                    showError(error.localizedDescription)
                }
            }
        }
    }
    
    private func handleRecordingSaved(url: URL, duration: TimeInterval) {
        // Disable complex animations
        // withAnimation(.easeInOut(duration: 0.3)) {
            currentRecordingURL = url
            totalDuration = duration
        // }
        
        // Save to Core Data
        saveRecordingToDatabase(url: url, duration: duration)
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
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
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