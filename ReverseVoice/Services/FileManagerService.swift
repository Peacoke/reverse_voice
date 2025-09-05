import Foundation

class FileManagerService {
    static let shared = FileManagerService()
    
    private let documentsDirectory: URL
    private let audioDirectory: URL
    private let tempDirectory: URL
    
    private init() {
        documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        audioDirectory = documentsDirectory.appendingPathComponent("Recordings")
        tempDirectory = FileManager.default.temporaryDirectory
        
        createDirectories()
    }
    
    private func createDirectories() {
        let directories = [audioDirectory]
        
        for directory in directories {
            if !FileManager.default.fileExists(atPath: directory.path) {
                do {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
                } catch {
                    print("Failed to create directory: \(directory.path), error: \(error)")
                }
            }
        }
    }
    
    func generateUniqueFileName(extension: String = "m4a") -> String {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let uuid = UUID().uuidString.prefix(8)
        return "\(timestamp)_\(uuid).\(`extension`)"
    }
    
    func audioFileURL(for fileName: String) -> URL {
        return audioDirectory.appendingPathComponent(fileName)
    }
    
    func tempFileURL(for fileName: String) -> URL {
        return tempDirectory.appendingPathComponent(fileName)
    }
    
    func cleanupTemporaryFiles() {
        do {
            let tempFiles = try FileManager.default.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
            let cutoffDate = Date().addingTimeInterval(-24 * 60 * 60) // 24 hours ago
            
            for fileURL in tempFiles {
                do {
                    let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
                    if let creationDate = attributes[.creationDate] as? Date,
                       creationDate < cutoffDate {
                        try FileManager.default.removeItem(at: fileURL)
                    }
                } catch {
                    print("Failed to remove temp file: \(fileURL), error: \(error)")
                }
            }
        } catch {
            print("Failed to cleanup temp files: \(error)")
        }
    }
    
    func calculateDirectorySize() -> Int64 {
        var totalSize: Int64 = 0
        
        do {
            let audioFiles = try FileManager.default.contentsOfDirectory(at: audioDirectory, includingPropertiesForKeys: [.fileSizeKey])
            
            for fileURL in audioFiles {
                let attributes = try fileURL.resourceValues(forKeys: [.fileSizeKey])
                totalSize += Int64(attributes.fileSize ?? 0)
            }
        } catch {
            print("Failed to calculate directory size: \(error)")
        }
        
        return totalSize
    }
    
    func deleteFile(at url: URL) throws {
        try FileManager.default.removeItem(at: url)
    }
}