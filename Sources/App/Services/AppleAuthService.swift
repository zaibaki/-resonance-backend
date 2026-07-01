import Vapor
import JWT

public struct AppleAuthService {
    public static func verifyToken(_ idToken: String, on req: Request) async throws -> AppleIdentityToken {
        let appleClientID = Environment.get("APPLE_CLIENT_ID") ?? "YOUR_APPLE_CLIENT_ID"
        
        let response = try await req.client.get("https://appleid.apple.com/auth/keys")
        let jwks = try response.content.decode(JWKS.self)
        
        let signers = JWTSigners()
        try signers.use(jwks: jwks)
        
        let token = try signers.verify(idToken, as: AppleIdentityToken.self)
        
        // AppleIdentityToken.verify(using:) verifies:
        // 1. Issuer is "https://appleid.apple.com"
        // 2. Token is not expired
        // We explicitly verify the audience (aud):
        try token.audience.verifyIntendedAudience(includes: appleClientID)
        
        return token
    }
}
