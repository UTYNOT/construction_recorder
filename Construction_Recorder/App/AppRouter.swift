import Foundation
import Observation
import SwiftUI

enum AppRoute: Hashable {
    case login
    case projectPicker
    case feed
    case recording(Project)
    case voiceNoteEdit(VoiceNote)
    case review(RFI)
    case preview(RFI)
    case detail(RFI)
    case logNote(RFI)
    case settings
}

@Observable
final class AppRouter {
    @ObservationIgnored
    private var storedRoute: AppRoute = .login

    /// Route changes are wrapped in an animation so screen swaps cross-fade
    /// instead of snapping.
    var route: AppRoute {
        get {
            access(keyPath: \.route)
            return storedRoute
        }
        set {
            withMutation(keyPath: \.route) {
                withAnimation(.easeInOut(duration: 0.22)) {
                    storedRoute = newValue
                }
            }
        }
    }

    func showProjectPicker() {
        route = .projectPicker
    }

    func showFeed() {
        route = .feed
    }
}
