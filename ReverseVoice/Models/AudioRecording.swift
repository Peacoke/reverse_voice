import Foundation
import CoreData

@objc(AudioRecording)
public class AudioRecording: NSManagedObject {
    
}

extension AudioRecording {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<AudioRecording> {
        return NSFetchRequest<AudioRecording>(entityName: "AudioRecording")
    }
    
    @NSManaged public var id: UUID?
    @NSManaged public var title: String?
    @NSManaged public var originalFileName: String?
    @NSManaged public var reversedFileName: String?
    @NSManaged public var duration: TimeInterval
    @NSManaged public var fileSize: Int64
    @NSManaged public var createdDate: Date?
    @NSManaged public var modifiedDate: Date?
    @NSManaged public var isStarred: Bool
    
    // Computed properties
    var originalFileURL: URL? {
        guard let fileName = originalFileName else { return nil }
        return FileManagerService.shared.audioFileURL(for: fileName)
    }
    
    var reversedFileURL: URL? {
        guard let fileName = reversedFileName else { return nil }
        return FileManagerService.shared.audioFileURL(for: fileName)
    }
}

// MARK: - Identifiable
extension AudioRecording: Identifiable {
    
}