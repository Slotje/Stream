import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseFirestoreSwift

enum FriendsServiceError: Error, LocalizedError {
    case notAuthenticated
    case cannotAddSelf

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Je bent niet ingelogd."
        case .cannotAddSelf:    return "Je kunt jezelf niet toevoegen."
        }
    }
}

@MainActor
final class FriendsService: ObservableObject {
    @Published private(set) var edges: [FriendEdge] = []

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?

    func start(uid: String) {
        listener?.remove()
        listener = db.collection("users").document(uid).collection("friends")
            .addSnapshotListener { [weak self] snap, _ in
                guard let self else { return }
                let items: [FriendEdge] = snap?.documents.compactMap { try? $0.data(as: FriendEdge.self) } ?? []
                Task { @MainActor in self.edges = items }
            }
    }

    func stop() {
        listener?.remove()
        listener = nil
        edges = []
    }

    var accepted: [FriendEdge] { edges.filter { $0.status == .accepted } }
    var incomingRequests: [FriendEdge] { edges.filter { $0.status == .pending && $0.direction == .incoming } }

    /// Writes both sides of the friend edge. Fails for unauthenticated or self-add.
    func sendRequest(to other: AppUser) async throws {
        guard let me = Auth.auth().currentUser else { throw FriendsServiceError.notAuthenticated }
        guard me.uid != other.id else { throw FriendsServiceError.cannotAddSelf }

        let myProfile = try await db.collection("users").document(me.uid).getDocument()
        let myUsername = myProfile.get("username") as? String ?? ""
        let myDisplay  = myProfile.get("displayName") as? String ?? ""

        let now = Date()
        let batch = db.batch()
        batch.setData([
            "id": other.id,
            "status": FriendStatus.pending.rawValue,
            "direction": FriendDirection.outgoing.rawValue,
            "createdAt": now,
            "username": other.username,
            "displayName": other.displayName
        ], forDocument: db.collection("users").document(me.uid).collection("friends").document(other.id))

        batch.setData([
            "id": me.uid,
            "status": FriendStatus.pending.rawValue,
            "direction": FriendDirection.incoming.rawValue,
            "createdAt": now,
            "username": myUsername,
            "displayName": myDisplay
        ], forDocument: db.collection("users").document(other.id).collection("friends").document(me.uid))

        try await batch.commit()
    }

    func accept(_ edge: FriendEdge) async throws {
        guard let me = Auth.auth().currentUser else { throw FriendsServiceError.notAuthenticated }
        let batch = db.batch()
        batch.updateData(["status": FriendStatus.accepted.rawValue],
                         forDocument: db.collection("users").document(me.uid).collection("friends").document(edge.id))
        batch.updateData(["status": FriendStatus.accepted.rawValue],
                         forDocument: db.collection("users").document(edge.id).collection("friends").document(me.uid))
        try await batch.commit()
    }

    func remove(_ edge: FriendEdge) async throws {
        guard let me = Auth.auth().currentUser else { throw FriendsServiceError.notAuthenticated }
        let batch = db.batch()
        batch.deleteDocument(db.collection("users").document(me.uid).collection("friends").document(edge.id))
        batch.deleteDocument(db.collection("users").document(edge.id).collection("friends").document(me.uid))
        try await batch.commit()
    }
}
