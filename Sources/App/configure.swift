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
    
    // Configure JWT
    let jwtSecret = Environment.get("JWT_SECRET") ?? "YOUR_JWT_SECRET"
    app.jwt.signers.use(.hs256(key: jwtSecret))
    
    // Register global middleware
    app.middleware.use(RateLimiterMiddleware())
    
    // Register routes
    try routes(app)
}
