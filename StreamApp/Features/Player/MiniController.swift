import SwiftUI
import GoogleCast
import UIKit

/// Host voor de Cast mini media-controller. Plaats deze view onderaan het scherm;
/// Google Cast SDK regelt show/hide op basis van sessie-state.
struct MiniController: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> MiniControllerHostViewController {
        MiniControllerHostViewController()
    }

    func updateUIViewController(_ uiViewController: MiniControllerHostViewController, context: Context) {}
}

final class MiniControllerHostViewController: UIViewController {
    private lazy var mini = GCKCastContext.sharedInstance().createMiniMediaControlsViewController()

    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(mini)
        mini.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mini.view)
        NSLayoutConstraint.activate([
            mini.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mini.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mini.view.topAnchor.constraint(equalTo: view.topAnchor),
            mini.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        mini.didMove(toParent: self)
    }
}
