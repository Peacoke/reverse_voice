import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settingsManager: SettingsManager
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            Form {
                // Audio Settings
                Section("Audio Settings") {
                    Picker("Recording Quality", selection: $settingsManager.appSettings.recordingQuality) {
                        ForEach(AppSettings.RecordingQuality.allCases, id: \.self) { quality in
                            Text(quality.displayName).tag(quality)
                        }
                    }
                    
                    Picker("Export Format", selection: $settingsManager.appSettings.exportFormat) {
                        ForEach(AppSettings.ExportFormat.allCases, id: \.self) { format in
                            Text(format.displayName).tag(format)
                        }
                    }
                    
                    Toggle("Auto Save", isOn: $settingsManager.appSettings.autoSave)
                }
                
                // Interface Settings
                Section("Interface") {
                    Picker("Appearance", selection: $settingsManager.appSettings.appearanceMode) {
                        ForEach(AppSettings.AppearanceMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    
                    Picker("Waveform Style", selection: $settingsManager.appSettings.waveformStyle) {
                        ForEach(AppSettings.WaveformStyle.allCases, id: \.self) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    
                    Toggle("Haptic Feedback", isOn: $settingsManager.appSettings.enableHapticFeedback)
                }
                
                // Other Settings
                Section("Other") {
                    Toggle("iCloud Sync", isOn: $settingsManager.appSettings.enableiCloudSync)
                    
                    NavigationLink("About") {
                        AboutView()
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .navigationBarItems(
                trailing: Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
            )
        }
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section {
                HStack {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.mint)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Reverse Voice")
                            .font(.title2)
                            .bold()
                        
                        Text("Version 1.0.0")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text("Audio Recorder & Reverser")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding(.vertical, 8)
            }
            
            Section("Features") {
                Label("Record High-Quality Audio", systemImage: "mic.fill")
                Label("Play Reversed Audio", systemImage: "backward.fill")
                Label("Multi-Format Export", systemImage: "square.and.arrow.up")
                Label("Audio Library Management", systemImage: "folder.fill")
            }
            
            Section("Support") {
                Link("Send Feedback", destination: URL(string: "mailto:support@reversevoice.com")!)
                Link("Privacy Policy", destination: URL(string: "https://reversevoice.com/privacy")!)
            }
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    SettingsView()
        .environmentObject(SettingsManager())
}