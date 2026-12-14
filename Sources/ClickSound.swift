// The click sound from stooocks.com (revenue/sounds/highlight.wav), played when a Settings line is clicked.

import AppKit

enum ClickSound {
    private static let sound = Bundle.main.url(forResource: "click", withExtension: "wav")
        .flatMap { NSSound(contentsOf: $0, byReference: false) }

    static func play() {
        guard let sound else { return }
        sound.stop() // restart on fast clicks
        sound.play()
    }
}
