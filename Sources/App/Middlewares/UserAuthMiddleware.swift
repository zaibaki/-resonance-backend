import Vapor
import Fluent
import JWT

public struct UserAuthMiddleware: AsyncMiddleware {
    public init() {}
    
    public func respond(to request: Request, chainingTo next: AsyncResponder) async throws -> Response {
        guard let token = request.headers.bearerAuthorization?.token else {
            throw Abort(.unauthorized, reason: "Missing Authorization header")
        }
        
        do {
            let payload = try request.jwt.verify(token, as: UserPayload.self)
            
            guard let userID = UUID(uuidString: payload.subject.value) else {
                throw Abort(.unauthorized, reason: "Invalid user ID format in token")
            }
            
            guard let user = try await User.find(userID, on: request.db) else {
                throw Abort(.unauthorized, reason: "User not found")
            }
            
            request.auth.login(user)
        } catch {
            throw Abort(.unauthorized, reason: "Invalid token: \(error.localizedDescription)")
        }
        
        return try await next.respond(to: request)
    }
}
