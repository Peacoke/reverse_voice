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