import SwiftUI

struct RecordButton: View {
    let isRecording: Bool
    let action: () -> Void
    
    @State private var pulseAmount: CGFloat = 1.0
    @State private var buttonScale: CGFloat = 1.0
    
    private let buttonSize: CGFloat = 80
    private let iconSize: CGFloat = 32
    
    var body: some View {
        Button(action: {
            // Haptic feedback
            let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
            impactFeedback.impactOccurred()
            
            // Simplified visual feedback - no complex animations
            // withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                buttonScale = 0.95
            // }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                // withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    buttonScale = 1.0
                // }
            }
            
            action()
        }) {
            ZStack {
                // Pulsing background (recording state) - simplified without gradients
                if isRecording {
                    Circle()
                        .fill(Color.red.opacity(0.2))
                        .frame(width: buttonSize * 2, height: buttonSize * 2)
                        .scaleEffect(pulseAmount)
                        // Temporarily disable complex animations
                        // .animation(
                        //     .easeInOut(duration: 1.2)
                        //     .repeatForever(autoreverses: true),
                        //     value: pulseAmount
                        // )
                        .opacity(isRecording ? 1.0 : 0.0)
                }
                
                // Main button - simplified without gradients and shadows
                Circle()
                    .fill(isRecording ? Color.red : Color.mint)
                    .frame(width: buttonSize, height: buttonSize)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.3), lineWidth: 2)
                    )
                    .overlay(
                        // Simple visual depth effect without shadow
                        Circle()
                            .fill(Color.white.opacity(0.1))
                            .frame(width: buttonSize * 0.6, height: buttonSize * 0.6)
                            .offset(y: -2)
                    )
                
                // Button icon
                Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: iconSize, weight: .medium))
                    .foregroundColor(.white)
                    .scaleEffect(isRecording ? 0.8 : 1.0)
                    // .animation(.easeInOut(duration: 0.2), value: isRecording)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(buttonScale * (isRecording ? 1.05 : 1.0))
        // .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isRecording)
        .onAppear {
            if isRecording {
                startPulseAnimation()
            }
        }
        .onChange(of: isRecording) { recording in
            if recording {
                startPulseAnimation()
            } else {
                pulseAmount = 1.0
            }
        }
    }
    
    private func startPulseAnimation() {
        pulseAmount = 1.3
    }
}

struct RecordButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    VStack(spacing: 40) {
        RecordButton(isRecording: false) {
            print("Start recording")
        }
        
        RecordButton(isRecording: true) {
            print("Stop recording")
        }
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}