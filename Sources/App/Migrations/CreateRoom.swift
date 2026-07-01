import Fluent

struct CreateRoom: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("rooms")
            .id()
            .field("code", .string, .required)
            .field("host_id", .uuid, .required, .references("users", "id"))
            .field("current_track_id", .uuid, .references("tracks", "id"))
            .field("is_playing", .bool, .required)
            .field("elapsed_time", .double, .required)
            .field("last_state_update", .datetime, .required)
            .unique(on: "code")
            .create()
    }
    
    func revert(on database: Database) async throws {
        try await database.schema("rooms").delete()
    }
}
