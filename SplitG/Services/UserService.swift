import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseFirestoreSwift

enum UserServiceError: Error, LocalizedError {
    case notAuthenticated
    case invalidUsername
    case usernameTaken

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Je bent niet ingelogd."
        case .invalidUsername:  return "Username mag alleen letters, cijfers en _ bevatten (3–20 tekens)."
        case .usernameTaken:    return "Die username is al bezet."
        }
    }
}

@MainActor
final class UserService: ObservableObject {
    @Published private(set) var profile: AppUser?
    @Published var isLoading = false

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?

    func observeProfile(uid: String) {
        listener?.remove()
        listener = db.collection("users").document(uid).addSnapshotListener { [weak self] snap, _ in
            guard let self else { return }
            let user = try? snap?.data(as: AppUser.self)
            Task { @MainActor in self.profile = user }
        }
    }

    func stop() {
        listener?.remove()
        listener = nil
        profile = nil
    }

    func claimUsername(_ raw: String, displayName: String) async throws {
        guard let user = Auth.auth().currentUser else { throw UserServiceError.notAuthenticated }
        let username = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        try validate(username: username)

        let usernameRef = db.collection("usernames").document(username)
        let userRef = db.collection("users").document(user.uid)

        try await db.runTransaction { transaction, errorPointer in
            do {
                let existing = try transaction.getDocument(usernameRef)
                if existing.exists {
                    errorPointer?.pointee = UserServiceError.usernameTaken as NSError
                    return nil
                }
                transaction.setData(["uid": user.uid], forDocument: usernameRef)
                transaction.setData([
                    "id": user.uid,
                    "username": username,
                    "displayName": displayName,
                    "createdAt": FieldValue.serverTimestamp(),
                    "postCount": 0,
                    "avgScore": 0
                ], forDocument: userRef)
                return nil
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
    }

    func searchByUsernamePrefix(_ raw: String) async throws -> [AppUser] {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        let end = q + "\u{f8ff}"
        let snap = try await db.collection("users")
            .whereField("username", isGreaterThanOrEqualTo: q)
            .whereField("username", isLessThan: end)
            .limit(to: 20)
            .getDocuments()
        return snap.documents.compactMap { try? $0.data(as: AppUser.self) }
    }

    func fetchUser(uid: String) async throws -> AppUser? {
        let snap = try await db.collection("users").document(uid).getDocument()
        return try snap.data(as: AppUser.self)
    }

    private func validate(username: String) throws {
        let pattern = "^[a-z0-9_]{3,20}$"
        let range = username.range(of: pattern, options: .regularExpression)
        if range == nil { throw UserServiceError.invalidUsername }
    }
}
