import SwiftUI

extension Array {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

enum WaveformStyle {
    case bars
    case line
    case dots
}

struct WaveformView: View {
    let audioLevel: Float
    let isRecording: Bool
    let style: WaveformStyle
    
    @State private var audioLevels: [Float] = []
    @State private var animatedAudioLevels: [Float] = []
    @State private var pulseAnimation: CGFloat = 1.0
    private let maxLevels = 60
    
    var body: some View {
        GeometryReader { geometry in
            // Use SwiftUI implementation only - no Canvas/Metal dependencies
            swiftUIWaveformView(size: geometry.size)
            .scaleEffect(isRecording ? pulseAnimation : 1.0)
            // .animation(.easeInOut(duration: 0.3), value: isRecording)
            .onReceive(Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()) { _ in
                if isRecording {
                    addAudioLevel(audioLevel)
                    updateAnimatedLevels()
                }
            }
            .onAppear {
                if isRecording {
                    startPulseAnimation()
                }
            }
            .onChange(of: isRecording) { recording in
                if recording {
                    // Clear previous recording data and start fresh
                    audioLevels.removeAll()
                    animatedAudioLevels.removeAll()
                    startPulseAnimation()
                } else {
                    stopPulseAnimation()
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
    
    // SwiftUI implementation without Canvas/Metal dependencies
    private func swiftUIWaveformView(size: CGSize) -> some View {
        HStack(alignment: .center, spacing: 1) {
            // Use real audio levels when recording, placeholder when not recording
            let levelsToUse: [Float]
            if isRecording && !audioLevels.isEmpty {
                levelsToUse = animatedAudioLevels.isEmpty ? audioLevels : animatedAudioLevels
            } else {
                levelsToUse = placeholderLevels
            }
            
            let centerHeight = size.height * 0.4
            
            ForEach(0..<maxLevels, id: \.self) { index in
                let level = levelsToUse[safe: index] ?? 0.0
                let barHeight = max(4, CGFloat(level) * centerHeight)
                
                RoundedRectangle(cornerRadius: 1)
                    .fill(colorForLevel(level))
                    .frame(width: 2, height: barHeight)
                    // .animation(.easeInOut(duration: 0.1), value: level)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var placeholderLevels: [Float] {
        [
            0.3, 0.6, 0.4, 0.8, 0.2, 0.9, 0.5, 0.7, 0.3, 0.6,
            0.4, 0.8, 0.2, 0.9, 0.5, 0.7, 0.3, 0.6, 0.4, 0.8,
            0.2, 0.9, 0.5, 0.7, 0.3, 0.6, 0.4, 0.8, 0.2, 0.9,
            0.5, 0.7, 0.3, 0.6, 0.4, 0.8, 0.2, 0.9, 0.5, 0.7,
            0.3, 0.6, 0.4, 0.8, 0.2, 0.9, 0.5, 0.7, 0.3, 0.6,
            0.4, 0.8, 0.2, 0.9, 0.5, 0.7, 0.3, 0.6, 0.4, 0.8
        ]
    }
    
    private func addAudioLevel(_ level: Float) {
        let normalizedLevel = max(0, min(1, level))
        audioLevels.append(normalizedLevel)
        
        if audioLevels.count > maxLevels {
            audioLevels.removeFirst()
        }
    }
    
    private func updateAnimatedLevels() {
        // Smooth animation for audio levels
        if animatedAudioLevels.count != audioLevels.count {
            animatedAudioLevels = audioLevels
        } else {
            // withAnimation(.easeInOut(duration: 0.1)) {
                for (index, targetLevel) in audioLevels.enumerated() {
                    let currentLevel = animatedAudioLevels[safe: index] ?? 0
                    let smoothedLevel = currentLevel + (targetLevel - currentLevel) * 0.3
                    if index < animatedAudioLevels.count {
                        animatedAudioLevels[index] = smoothedLevel
                    }
                }
            // }
        }
    }
    
    private func startPulseAnimation() {
        // Disable complex animations to avoid Metal issues
        // withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
            pulseAnimation = 1.02
        // }
    }
    
    private func stopPulseAnimation() {
        // withAnimation(.easeInOut(duration: 0.3)) {
            pulseAnimation = 1.0
        // }
    }
    
    private func colorForLevel(_ level: Float) -> Color {
        if level > 0.8 {
            return .red.opacity(0.8)
        } else if level > 0.6 {
            return .orange.opacity(0.8)
        } else if level > 0.3 {
            return .mint.opacity(0.8)
        } else {
            return .mint.opacity(0.4)
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        WaveformView(audioLevel: 0.5, isRecording: false, style: .bars)
            .frame(height: 120)
        
        WaveformView(audioLevel: 0.8, isRecording: true, style: .bars)
            .frame(height: 120)
    }
    .padding()
}