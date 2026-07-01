import Fluent
import Vapor

final class User: Model, Content, Authenticatable, @unchecked Sendable {
    static let schema = "users"
    
    @ID(key: .id)
    var id: UUID?
    
    @Field(key: "email")
    var email: String
    
    @Field(key: "name")
    var name: String
    
    @OptionalField(key: "avatar_url")
    var avatarURL: String?
    
    @OptionalField(key: "google_sub")
    var googleSub: String?
    
    @OptionalField(key: "apple_sub")
    var appleSub: String?
    
    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?
    
    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?
    
    init() { }
    
    init(id: UUID? = nil, email: String, name: String, avatarURL: String? = nil, googleSub: String? = nil, appleSub: String? = nil) {
        self.id = id
        self.email = email
        self.name = name
        self.avatarURL = avatarURL
        self.googleSub = googleSub
        self.appleSub = appleSub
    }
}
