import Vapor
import Fluent
import JWT

struct AuthController: RouteCollection, Sendable {
    init() {}
    
    func boot(routes: RoutesBuilder) throws {
        let auth = routes.grouped("api", "auth")
        auth.post("google", use: googleAuth)
        auth.post("apple", use: appleAuth)
    }
    
    struct AuthInput: Content {
        let idToken: String
    }
    
    struct AuthResponse: Content {
        let token: String
        let user: User
        
        init(token: String, user: User) {
            self.token = token
            self.user = user
        }
    }
    
    @Sendable
    func googleAuth(req: Request) async throws -> AuthResponse {
        let input = try req.content.decode(AuthInput.self)
        let googleToken = try await GoogleAuthService.verifyToken(input.idToken, on: req)
        
        guard let email = googleToken.email else {
            throw Abort(.badRequest, reason: "Google token is missing email claim")
        }
        let sub = googleToken.subject.value
        let name = googleToken.name ?? googleToken.email?.components(separatedBy: "@").first ?? "Google User"
        let avatarURL = googleToken.picture
        
        var user = try await User.query(on: req.db)
            .group(.or) { group in
                group.filter(\.$googleSub == sub)
                     .filter(\.$email == email)
            }
            .first()
        
        if let existingUser = user {
            var modified = false
            if existingUser.googleSub == nil {
                existingUser.googleSub = sub
                modified = true
            }
            if existingUser.avatarURL == nil, let avatarURL {
                existingUser.avatarURL = avatarURL
                modified = true
            }
            if modified {
                try await existingUser.update(on: req.db)
            }
            user = existingUser
        } else {
            let newUser = User(
                email: email,
                name: name,
                avatarURL: avatarURL,
                googleSub: sub,
                appleSub: nil
            )
            try await newUser.create(on: req.db)
            user = newUser
        }
        
        guard let finalUser = user else {
            throw Abort(.internalServerError, reason: "Could not find or create user")
        }
        
        let userID = try finalUser.requireID()
        let payload = UserPayload(
            subject: .init(value: userID.uuidString),
            expiration: .init(value: Date().addingTimeInterval(3600 * 24)),
            email: .init(value: finalUser.email)
        )
        
        let token = try req.jwt.sign(payload)
        return AuthResponse(token: token, user: finalUser)
    }
    
    @Sendable
    func appleAuth(req: Request) async throws -> AuthResponse {
        let input = try req.content.decode(AuthInput.self)
        let appleToken = try await AppleAuthService.verifyToken(input.idToken, on: req)
        
        guard let email = appleToken.email else {
            throw Abort(.badRequest, reason: "Apple token is missing email claim")
        }
        let sub = appleToken.subject.value
        let name = appleToken.email?.components(separatedBy: "@").first ?? "Apple User"
        
        var user = try await User.query(on: req.db)
            .group(.or) { group in
                group.filter(\.$appleSub == sub)
                     .filter(\.$email == email)
            }
            .first()
        
        if let existingUser = user {
            var modified = false
            if existingUser.appleSub == nil {
                existingUser.appleSub = sub
                modified = true
            }
            if modified {
                try await existingUser.update(on: req.db)
            }
            user = existingUser
        } else {
            let newUser = User(
                email: email,
                name: name,
                avatarURL: nil,
                googleSub: nil,
                appleSub: sub
            )
            try await newUser.create(on: req.db)
            user = newUser
        }
        
        guard let finalUser = user else {
            throw Abort(.internalServerError, reason: "Could not find or create user")
        }
        
        let userID = try finalUser.requireID()
        let payload = UserPayload(
            subject: .init(value: userID.uuidString),
            expiration: .init(value: Date().addingTimeInterval(3600 * 24)),
            email: .init(value: finalUser.email)
        )
        
        let token = try req.jwt.sign(payload)
        return AuthResponse(token: token, user: finalUser)
    }
}
