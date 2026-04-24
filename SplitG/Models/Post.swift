import Foundation

struct Post: Codable, Identifiable, Hashable {
    let id: String
    let uid: String
    let username: String
    let displayName: String
    let score: Int
    let splitRatio: Double
    let imageURL: String
    let caption: String?
    let createdAt: Date
}
