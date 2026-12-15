// Updates through Sparkle: once a day Pairs reads pairs.eftegarie.com/appcast.xml.
// A new version downloads quietly and installs when Pairs quits (logout, restart),
// or right away from UPDATE AVAILABLE [RESTART PAIRS]. Each update must carry
// Pairs' own signature, so nobody else can ship one.

import Foundation
import Sparkle

final class Updates: NSObject, ObservableObject, SPUUpdaterDelegate {
    static let shared = Updates()

    private var controller: SPUStandardUpdaterController!
    private var updater: SPUUpdater { controller.updater }

    // Set once an update has downloaded and waits to be installed.
    @Published private(set) var installNow: (() -> Void)?

    @Published var automatic = true {
        didSet {
            updater.automaticallyChecksForUpdates = automatic
            updater.automaticallyDownloadsUpdates = automatic
        }
    }

    private override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: nil)
        automatic = updater.automaticallyChecksForUpdates && updater.automaticallyDownloadsUpdates
    }

    // Returning true means Pairs tells the user itself (the menu and Settings line).
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock: @escaping () -> Void) -> Bool {
        DispatchQueue.main.async { self.installNow = immediateInstallationBlock }
        return true
    }
}
