import SwiftUI

struct FriendsView: View {
    @EnvironmentObject private var friendsService: FriendsService
    @State private var error: String?

    var body: some View {
        List {
            if !friendsService.incomingRequests.isEmpty {
                Section("Verzoeken") {
                    ForEach(friendsService.incomingRequests) { edge in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(edge.displayName).font(.headline)
                                Text("@\(edge.username)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Accepteren") { accept(edge) }
                                .buttonStyle(.borderedProminent)
                                .tint(GuinnessTheme.guinnessGold)
                            Button("Negeren", role: .destructive) { remove(edge) }
                                .buttonStyle(.bordered)
                        }
                    }
                }
            }

            Section("Vrienden") {
                if friendsService.accepted.isEmpty {
                    Text("Nog geen vrienden. Tik op 'Vrienden zoeken' om te beginnen.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(friendsService.accepted) { edge in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(edge.displayName).font(.headline)
                                Text("@\(edge.username)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                remove(edge)
                            } label: {
                                Image(systemName: "trash")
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
        .navigationTitle("Vrienden")
    }

    private func accept(_ edge: FriendEdge) {
        Task {
            do { try await friendsService.accept(edge) }
            catch { self.error = error.localizedDescription }
        }
    }

    private func remove(_ edge: FriendEdge) {
        Task {
            do { try await friendsService.remove(edge) }
            catch { self.error = error.localizedDescription }
        }
    }
}
