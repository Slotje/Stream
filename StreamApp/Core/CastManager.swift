import Foundation
import Combine
import GoogleCast

@MainActor
final class CastManager: NSObject, ObservableObject {
    static let shared = CastManager()

    @Published private(set) var connectionState: GCKConnectionState = .disconnected
    @Published private(set) var deviceName: String?
    @Published private(set) var currentItemTitle: String?

    private let sessionManager: GCKSessionManager

    private override init() {
        self.sessionManager = GCKCastContext.sharedInstance().sessionManager
        super.init()
        sessionManager.add(self)
        refreshState()
    }

    var isConnected: Bool { connectionState == .connected }

    /// Laad een video-item naar de actieve Chromecast-sessie.
    /// - Parameters:
    ///   - url: directe video-URL of HLS master playlist.
    ///   - title: getoonde titel op de receiver.
    ///   - subtitle: bv. "Film · 2021" of "S01E04 — Aflevering".
    ///   - posterURL: kunstwerk voor de receiver UI.
    ///   - contentType: MIME-type; HLS = `application/x-mpegURL`, MP4 = `video/mp4`.
    ///   - startSeconds: positie om vanaf te beginnen.
    @discardableResult
    func load(
        url: URL,
        title: String,
        subtitle: String? = nil,
        posterURL: URL? = nil,
        contentType: String = "video/mp4",
        startSeconds: TimeInterval = 0
    ) -> Bool {
        guard let client = sessionManager.currentCastSession?.remoteMediaClient else {
            return false
        }

        let metadata = GCKMediaMetadata(metadataType: .movie)
        metadata.setString(title, forKey: kGCKMetadataKeyTitle)
        if let subtitle { metadata.setString(subtitle, forKey: kGCKMetadataKeySubtitle) }
        if let posterURL {
            metadata.addImage(GCKImage(url: posterURL, width: 480, height: 720))
        }

        let builder = GCKMediaInformationBuilder(contentURL: url)
        builder.contentType = contentType
        builder.streamType = .buffered
        builder.metadata = metadata

        let options = GCKMediaLoadOptions()
        options.autoplay = true
        options.playPosition = startSeconds

        client.loadMedia(builder.build(), with: options)
        currentItemTitle = title
        return true
    }

    func stop() {
        sessionManager.currentCastSession?.remoteMediaClient?.stop()
    }

    func endSession() {
        sessionManager.endSessionAndStopCasting(true)
    }

    // MARK: - State sync

    private func refreshState() {
        if let session = sessionManager.currentCastSession {
            connectionState = session.connectionState
            deviceName = session.device.friendlyName
        } else {
            connectionState = .disconnected
            deviceName = nil
        }
    }
}

extension CastManager: GCKSessionManagerListener {
    nonisolated func sessionManager(_ sessionManager: GCKSessionManager,
                                    didStart session: GCKSession) {
        Task { @MainActor in self.refreshState() }
    }

    nonisolated func sessionManager(_ sessionManager: GCKSessionManager,
                                    didResumeSession session: GCKSession) {
        Task { @MainActor in self.refreshState() }
    }

    nonisolated func sessionManager(_ sessionManager: GCKSessionManager,
                                    didEnd session: GCKSession,
                                    withError error: Error?) {
        Task { @MainActor in
            self.refreshState()
            self.currentItemTitle = nil
        }
    }

    nonisolated func sessionManager(_ sessionManager: GCKSessionManager,
                                    didFailToStart session: GCKSession,
                                    withError error: Error) {
        Task { @MainActor in self.refreshState() }
    }
}
