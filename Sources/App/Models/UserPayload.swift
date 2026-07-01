import JWT
import Vapor

public struct StringClaim: JWTClaim, Equatable, ExpressibleByStringLiteral {
    public var value: String
    
    public init(value: String) {
        self.value = value
    }
}

public struct UserPayload: JWTPayload {
    public enum CodingKeys: String, CodingKey {
        case subject = "sub"
        case expiration = "exp"
        case email = "email"
    }

    public var subject: SubjectClaim
    public var expiration: ExpirationClaim
    public var email: StringClaim

    public init(subject: SubjectClaim, expiration: ExpirationClaim, email: StringClaim) {
        self.subject = subject
        self.expiration = expiration
        self.email = email
    }

    public func verify(using signer: JWTSigner) throws {
        try self.expiration.verifyNotExpired()
    }
}
