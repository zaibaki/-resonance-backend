import Fluent
import Vapor

final class Track: Model, Content, @unchecked Sendable {
    static let schema = "tracks"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "title")
    var title: String
    
    @Field(key: "artist")
    var artist: String
    
    @Field(key: "album")
    var album: String
    
    @Field(key: "audio_url")
    var audioURL: String
    
    @Field(key: "duration")
    var duration: Double
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    init() { }
    
    init(id: UUID? = nil, title: String, artist: String, album: String, audioURL: String, duration: Double) {
        self.id = id
        self.title = title
        self.artist = artist
        self.album = album
        self.audioURL = audioURL
        self.duration = duration
    }
}
