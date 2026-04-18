import SwiftUI

struct ConnectView: View {
    @EnvironmentObject private var auth: AuthStore

    @State private var serverURL: String = ""
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var serverInfo: PublicSystemInfo?
    @State private var isWorking = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("https://jellyfin.lokaal:8096", text: $serverURL)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(action: { Task { await validateServer() } }) {
                        if isWorking && serverInfo == nil {
                            ProgressView()
                        } else {
                            Text("Controleer server")
                        }
                    }
                    .disabled(normalizedURL == nil || isWorking)
                } header: {
                    Text("Server")
                } footer: {
                    if let info = serverInfo {
                        Text("Verbonden met \(info.serverName ?? "Jellyfin") (v\(info.version ?? "?"))")
                            .foregroundStyle(.green)
                    }
                }

                if serverInfo != nil {
                    Section("Inloggen") {
                        TextField("Gebruikersnaam", text: $username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        SecureField("Wachtwoord", text: $password)
                        Button(action: { Task { await signIn() } }) {
                            if isWorking {
                                ProgressView()
                            } else {
                                Text("Inloggen")
                            }
                        }
                        .disabled(username.isEmpty || isWorking)
                    }
                }

                if let error {
                    Section {
                        Text(error).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Stream")
        }
    }

    private var normalizedURL: URL? {
        var trimmed = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if !trimmed.contains("://") { trimmed = "http://" + trimmed }
        return URL(string: trimmed)
    }

    @MainActor
    private func validateServer() async {
        guard let url = normalizedURL else { return }
        isWorking = true
        error = nil
        defer { isWorking = false }
        do {
            let client = JellyfinClient(serverURL: url)
            serverInfo = try await client.publicInfo()
        } catch {
            serverInfo = nil
            self.error = "Server niet bereikbaar: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func signIn() async {
        guard let url = normalizedURL else { return }
        isWorking = true
        error = nil
        defer { isWorking = false }
        do {
            let client = JellyfinClient(serverURL: url)
            let result = try await client.authenticate(username: username, password: password)
            auth.save(.init(
                serverURL: url,
                userId: result.user.id,
                userName: result.user.name,
                accessToken: result.accessToken
            ))
        } catch {
            self.error = "Inloggen mislukt: \(error.localizedDescription)"
        }
    }
}
