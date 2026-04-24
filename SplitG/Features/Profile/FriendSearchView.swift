import SwiftUI

struct FriendSearchView: View {
    @EnvironmentObject private var userService: UserService
    @EnvironmentObject private var friendsService: FriendsService

    @State private var query = ""
    @State private var results: [AppUser] = []
    @State private var isSearching = false
    @State private var error: String?
    @State private var sentTo: Set<String> = []

    var body: some View {
        List {
            Section {
                TextField("Zoek op username", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit(runSearch)
                Button("Zoeken") { runSearch() }
                    .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty)
            }

            if isSearching {
                Section {
                    HStack { ProgressView(); Text("Zoeken…") }
                }
            }

            if !results.isEmpty {
                Section("Resultaten") {
                    ForEach(results) { user in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.displayName).font(.headline)
                                Text("@\(user.username)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if sentTo.contains(user.id) || friendsService.edges.contains(where: { $0.id == user.id }) {
                                Text("Verzonden").font(.caption).foregroundStyle(.secondary)
                            } else {
                                Button("Toevoegen") { invite(user) }
                                    .buttonStyle(.borderedProminent)
                                    .tint(GuinnessTheme.guinnessGold)
                            }
                        }
                    }
                }
            }

            if let error {
                Text(error).foregroundStyle(.red)
            }
        }
        .scrollContentBackground(.hidden)
        .background(GuinnessTheme.stoutBlack.ignoresSafeArea())
        .navigationTitle("Zoeken")
    }

    private func runSearch() {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        isSearching = true
        error = nil
        Task {
            defer { isSearching = false }
            do {
                results = try await userService.searchByUsernamePrefix(query)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    private func invite(_ user: AppUser) {
        Task {
            do {
                try await friendsService.sendRequest(to: user)
                sentTo.insert(user.id)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
