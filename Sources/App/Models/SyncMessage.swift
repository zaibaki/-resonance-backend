import Foundation

public struct SyncMessage: Codable, Sendable {
    public let event: String
    
    // Join / Leave
    public let roomCode: String?
    
    // Sync Track
    public let trackId: UUID?
    public let title: String?
    public let artist: String?
    public let album: String?
    public let audioURL: String?
    public let duration: Double?
    
    // Playback State
    public let isPlaying: Bool?
    public let elapsedTime: Double?
    public let timestamp: Date?
    
    // Error / Custom
    public let error: String?
    
    public init(
        event: String,
        roomCode: String? = nil,
        trackId: UUID? = nil,
        title: String? = nil,
        artist: String? = nil,
        album: String? = nil,
        audioURL: String? = nil,
        duration: Double? = nil,
        isPlaying: Bool? = nil,
        elapsedTime: Double? = nil,
        timestamp: Date? = nil,
        error: String? = nil
    ) {
        self.event = event
        self.roomCode = roomCode
        self.trackId = trackId
        self.title = title
        self.artist = artist
        self.album = album
        self.audioURL = audioURL
        self.duration = duration
        self.isPlaying = isPlaying
        self.elapsedTime = elapsedTime
        self.timestamp = timestamp
        self.error = error
    }
}
