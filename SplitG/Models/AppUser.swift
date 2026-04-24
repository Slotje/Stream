import Foundation

struct AppUser: Codable, Identifiable, Hashable {
    let id: String          // Firebase uid
    var username: String    // lowercase
    var displayName: String
    var createdAt: Date
    var photoURL: String?
    var postCount: Int
    var avgScore: Double

    enum CodingKeys: String, CodingKey {
        case id
        case username
        case displayName
        case createdAt
        case photoURL
        case postCount
        case avgScore
    }
}
