import SwiftUI
import GoogleCast

/// SwiftUI-wrapper rond GCKUICastButton. De knop verandert automatisch van
/// staat: verborgen als er geen apparaten zijn, gevuld als er wél geconnect is.
struct CastButton: UIViewRepresentable {
    var tint: UIColor = .label

    func makeUIView(context: Context) -> GCKUICastButton {
        let button = GCKUICastButton(frame: CGRect(x: 0, y: 0, width: 24, height: 24))
        button.tintColor = tint
        return button
    }

    func updateUIView(_ uiView: GCKUICastButton, context: Context) {
        uiView.tintColor = tint
    }
}
