import Vapor
import Fluent
import FluentSQLiteDriver

public func configure(_ app: Application) async throws {
    // Configure database
    app.databases.use(.sqlite(.file("db.sqlite")), as: .sqlite)
    
    // Register migrations
    app.migrations.add(CreateUser())
    app.migrations.add(CreateTrack())
    app.migrations.add(CreateRoom())
    
    // Register routes
    try routes(app)
}
