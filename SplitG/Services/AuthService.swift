import Foundation
import AuthenticationServices
import CryptoKit
import FirebaseAuth

@MainActor
final class AuthService: NSObject, ObservableObject {
    @Published private(set) var firebaseUser: User?
    @Published var isSigningIn = false
    @Published var lastError: String?

    private var currentNonce: String?
    private var stateHandle: AuthStateDidChangeListenerHandle?

    override init() {
        super.init()
        firebaseUser = Auth.auth().currentUser
        stateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in self?.firebaseUser = user }
        }
    }

    deinit {
        if let handle = stateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    func prepareAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonce()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)
    }

    func handleAppleCompletion(_ result: Result<ASAuthorization, Error>) async {
        isSigningIn = true
        defer { isSigningIn = false }
        switch result {
        case .failure(let error):
            lastError = error.localizedDescription
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
                  let nonce = currentNonce,
                  let tokenData = credential.identityToken,
                  let tokenString = String(data: tokenData, encoding: .utf8)
            else {
                lastError = "Ongeldige Apple-credential."
                return
            }
            let firebaseCredential = OAuthProvider.appleCredential(
                withIDToken: tokenString,
                rawNonce: nonce,
                fullName: credential.fullName
            )
            do {
                _ = try await Auth.auth().signIn(with: firebaseCredential)
            } catch {
                lastError = error.localizedDescription
            }
        }
    }

    func signOut() {
        try? Auth.auth().signOut()
    }

    // MARK: - Nonce helpers (per Firebase docs)

    private static func randomNonce(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remaining = length
        while remaining > 0 {
            var random: UInt8 = 0
            let status = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
            guard status == errSecSuccess else { continue }
            if random < charset.count {
                result.append(charset[Int(random)])
                remaining -= 1
            }
        }
        return result
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
