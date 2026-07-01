import Vapor
import JWT

public struct GoogleAuthService {
    public static func verifyToken(_ idToken: String, on req: Request) async throws -> GoogleIdentityToken {
        let googleClientID = Environment.get("GOOGLE_CLIENT_ID") ?? "YOUR_GOOGLE_CLIENT_ID"
        
        let response = try await req.client.get("https://www.googleapis.com/oauth2/v3/certs")
        let jwks = try response.content.decode(JWKS.self)
        
        let signers = JWTSigners()
        try signers.use(jwks: jwks)
        
        let token = try signers.verify(idToken, as: GoogleIdentityToken.self)
        
        // GoogleIdentityToken.verify(using:) verifies:
        // 1. Issuer is "accounts.google.com" or "https://accounts.google.com"
        // 2. Token is not expired
        // We explicitly verify the audience (aud):
        try token.audience.verifyIntendedAudience(includes: googleClientID)
        
        return token
    }
}
