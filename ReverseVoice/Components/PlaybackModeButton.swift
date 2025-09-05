import SwiftUI

struct PlaybackModeButton: View {
    let title: String
    let isSelected: Bool
    let isActive: Bool
    let isReverse: Bool
    let action: () -> Void
    
    init(title: String, isSelected: Bool = false, isActive: Bool = false, isReverse: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.isActive = isActive
        self.isReverse = isReverse
        self.action = action
    }
    
    private var buttonColor: Color {
        if isActive {
            return isReverse ? .mint : .mint
        } else if isSelected {
            return Color(.systemGray5)
        } else {
            return Color(.systemBackground)
        }
    }
    
    private var textColor: Color {
        if isActive {
            return .white
        } else {
            return .primary
        }
    }
    
    private var strokeColor: Color {
        if isActive {
            return isReverse ? .mint : .mint
        } else {
            return Color(.systemGray4)
        }
    }
    
    var body: some View {
        Button(action: {
            // Haptic feedback based on action type
            if isActive {
                // Stopping playback - light feedback
                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                impactFeedback.impactOccurred()
            } else {
                // Starting playback - medium feedback
                let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
                impactFeedback.impactOccurred()
            }
            
            action()
        }) {
            HStack(spacing: 8) {
                // Play icon
                Image(systemName: getPlayIcon())
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(textColor)
                
                // Title
                Text(title)
                    .fontWeight(.medium)
                    .foregroundColor(textColor)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(buttonColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(strokeColor, lineWidth: 1)
                    )
            )
            .scaleEffect(isActive ? 1.05 : 1.0)
            // Disable complex animations to avoid Metal issues
            // .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isActive)
            // .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isSelected)
        }
        .buttonStyle(PlaybackButtonStyle())
    }
    
    private func getPlayIcon() -> String {
        if isActive {
            return "pause.fill"
        } else if isReverse {
            return "backward.fill"
        } else {
            return "play.fill"
        }
    }
}

struct PlaybackButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            // .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    VStack(spacing: 20) {
        HStack(spacing: 20) {
            PlaybackModeButton(
                title: "Normal Play",
                isSelected: false,
                isActive: false
            ) {}
            
            PlaybackModeButton(
                title: "Reverse Play",
                isSelected: false,
                isActive: false,
                isReverse: true
            ) {}
        }
        
        HStack(spacing: 20) {
            PlaybackModeButton(
                title: "Normal Play",
                isSelected: true,
                isActive: false
            ) {}
            
            PlaybackModeButton(
                title: "Reverse Play",
                isSelected: false,
                isActive: true,
                isReverse: true
            ) {}
        }
    }
    .padding()
}