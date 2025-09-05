import SwiftUI

extension Color {
    // App specific colors
    static let recordingRed = Color(red: 1.0, green: 0.23, blue: 0.19)
    static let waveformMint = Color.mint
    static let playbackBlue = Color.blue
    
    // Dynamic colors for light/dark mode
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
    
    // Solid colors for better compatibility (avoiding Metal dependencies)
    static let mintSolid = Color.mint
    static let redSolid = Color.red
}