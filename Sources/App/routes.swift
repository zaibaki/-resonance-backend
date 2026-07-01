import Vapor

public func routes(_ app: Application) throws {
    app.get { req async in
        "It works!"
    }
    
    try app.register(collection: AuthController())
    try app.register(collection: WebSocketController())
}
