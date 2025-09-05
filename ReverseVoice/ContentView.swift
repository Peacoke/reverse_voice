import SwiftUI

struct ContentView: View {
    @StateObject private var recordingService = AudioRecordingService()
    @StateObject private var playbackService = AudioPlaybackService()
    @State private var isLaunching = true
    
    var body: some View {
        RecordView()
            .environmentObject(recordingService)
            .environmentObject(playbackService)
            .scaleEffect(isLaunching ? 0.9 : 1.0)
            .opacity(isLaunching ? 0.0 : 1.0)
            .onAppear {
                // Disable complex launch animations to avoid Metal issues
                // withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.1)) {
                    isLaunching = false
                // }
            }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}