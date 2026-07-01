import Vapor
import JWT

public actor RateLimiterActor {
    private var requests: [String: [Date]] = [:]
    private let limit: Int
    private let window: TimeInterval
    
    public init(limit: Int = 60, window: TimeInterval = 60.0) {
        self.limit = limit
        self.window = window
    }
    
    public func isAllowed(key: String) -> Bool {
        let now = Date()
        let cutoff = now.addingTimeInterval(-window)
        
        var timestamps = requests[key] ?? []
        timestamps = timestamps.filter { $0 > cutoff }
        
        if timestamps.count < limit {
            timestamps.append(now)
            requests[key] = timestamps
            return true
        } else {
            requests[key] = timestamps
            return false
        }
    }
}

public struct RateLimiterMiddleware: AsyncMiddleware, Sendable {
    private let actor: RateLimiterActor
    
    public init(limit: Int = 60, window: TimeInterval = 60.0) {
        self.actor = RateLimiterActor(limit: limit, window: window)
    }
    
    public func respond(to request: Request, chainingTo next: AsyncResponder) async throws -> Response {
        var key = request.remoteAddress?.ipAddress ?? "unknown"
        
        // Attempt to identify user via logged in user, bearer auth, or query token
        if let user = request.auth.get(User.self), let userId = user.id {
            key = userId.uuidString
        } else if let token = request.headers.bearerAuthorization?.token {
            if let payload = try? request.jwt.verify(token, as: UserPayload.self) {
                key = payload.subject.value
            }
        } else if let token: String = request.query["token"] {
            if let payload = try? request.jwt.verify(token, as: UserPayload.self) {
                key = payload.subject.value
            }
        }
        
        let allowed = await actor.isAllowed(key: key)
        guard allowed else {
            throw Abort(.tooManyRequests, reason: "Rate limit exceeded. Please try again later.")
        }
        
        return try await next.respond(to: request)
    }
}
