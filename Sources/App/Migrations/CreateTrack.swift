import Fluent

struct CreateTrack: AsyncMigration {
    func prepare(on database: Database) async throws {
        try await database.schema("tracks")
            .id()
            .field("title", .string, .required)
            .field("artist", .string, .required)
            .field("album", .string, .required)
            .field("audio_url", .string, .required)
            .field("duration", .double, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .create()
    }
    
    func revert(on database: Database) async throws {
        try await database.schema("tracks").delete()
    }
}
