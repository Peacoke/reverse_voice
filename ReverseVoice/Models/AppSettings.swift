import SwiftUI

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