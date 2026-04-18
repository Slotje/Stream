import Foundation
import Combine

@MainActor
final class AuthStore: ObservableObject {
    @Published private(set) var session: Session?

    struct Session: Equatable {
        let serverURL: URL
        let userId: String
        let userName: String
        let accessToken: String
    }

    private enum Keys {
        static let serverURL = "jellyfin.serverURL"
        static let userId = "jellyfin.userId"
        static let userName = "jellyfin.userName"
        static let token = "jellyfin.accessToken"
    }

    init() {
        self.session = Self.restore()
    }

    var isAuthenticated: Bool { session != nil }

    func save(_ session: Session) {
        KeychainStore.set(session.serverURL.absoluteString, for: Keys.serverURL)
        KeychainStore.set(session.userId, for: Keys.userId)
        KeychainStore.set(session.userName, for: Keys.userName)
        KeychainStore.set(session.accessToken, for: Keys.token)
        self.session = session
    }

    func signOut() {
        KeychainStore.delete(Keys.serverURL)
        KeychainStore.delete(Keys.userId)
        KeychainStore.delete(Keys.userName)
        KeychainStore.delete(Keys.token)
        self.session = nil
    }

    private static func restore() -> Session? {
        guard let urlString = KeychainStore.get(Keys.serverURL),
              let url = URL(string: urlString),
              let userId = KeychainStore.get(Keys.userId),
              let userName = KeychainStore.get(Keys.userName),
              let token = KeychainStore.get(Keys.token) else {
            return nil
        }
        return Session(serverURL: url, userId: userId, userName: userName, accessToken: token)
    }
}
