import Foundation

enum FriendStatus: String, Codable {
    case pending
    case accepted
}

enum FriendDirection: String, Codable {
    case outgoing
    case incoming
}

struct FriendEdge: Codable, Identifiable, Hashable {
    let id: String        // friendUid
    var status: FriendStatus
    var direction: FriendDirection
    var createdAt: Date
    var username: String
    var displayName: String
}
