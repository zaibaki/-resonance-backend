import Fluent
import Vapor

final class Room: Model, Content, @unchecked Sendable {
    static let schema = "rooms"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "code")
    var code: String
    
    @Parent(key: "host_id")
    var host: User
    
    @OptionalParent(key: "current_track_id")
    var currentTrack: Track?
    
    @Field(key: "is_playing")
    var isPlaying: Bool
    
    @Field(key: "elapsed_time")
    var elapsedTime: Double
    
    @Field(key: "last_state_update")
    var lastStateUpdate: Date
    
    init() { }
    
    init(id: UUID? = nil, code: String, hostID: User.IDValue, currentTrackID: Track.IDValue? = nil, isPlaying: Bool, elapsedTime: Double, lastStateUpdate: Date) {
        self.id = id
        self.code = code
        self.$host.id = hostID
        self.$currentTrack.id = currentTrackID
        self.isPlaying = isPlaying
        self.elapsedTime = elapsedTime
        self.lastStateUpdate = lastStateUpdate
    }
}
