import SwiftUI

struct PickUsernameView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var userService: UserService

    @State private var username = ""
    @State private var displayName = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 20) {
            Text("Kies je username")
                .font(.title2).bold()
                .foregroundStyle(GuinnessTheme.creamFoam)
                .padding(.top, 40)

            Text("Vrienden zoeken jou op deze naam. 3–20 tekens, alleen letters, cijfers en _")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)

            VStack(alignment: .leading, spacing: 8) {
                Text("Username").font(.caption).foregroundStyle(.secondary)
                TextField("bv. jantje_01", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(12)
                    .background(.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Text("Weergavenaam").font(.caption).foregroundStyle(.secondary)
                TextField("Jan Jansen", text: $displayName)
                    .padding(12)
                    .background(.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding(.horizontal, 24)

            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 24)
            }

            Spacer()

            Button(action: save) {
                if isSaving { ProgressView().tint(.black) }
                else { Text("Opslaan").font(.headline) }
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(GuinnessTheme.guinnessGold)
            .foregroundStyle(.black)
            .clipShape(Capsule())
            .padding(.horizontal, 32)
            .disabled(isSaving || username.trimmingCharacters(in: .whitespaces).isEmpty)

            Button("Uitloggen") { auth.signOut() }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)
        }
        .foregroundStyle(GuinnessTheme.creamFoam)
    }

    private func save() {
        errorMessage = nil
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                let fallback = auth.firebaseUser?.displayName ?? ""
                let name = displayName.isEmpty ? fallback : displayName
                try await userService.claimUsername(username, displayName: name)
            } catch {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}
