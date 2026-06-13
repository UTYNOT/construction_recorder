import Foundation
import Observation
import SwiftUI

enum AppRoute: Hashable {
    case login
    case projectPicker
    case feed
    case recording(Project)
    case recordMore(VoiceNote)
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

    /// Back-navigation history. `push` remembers the current route; `back` pops to it.
    @ObservationIgnored
    private(set) var history: [AppRoute] = []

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

    /// Navigate forward, remembering the current screen so `back()` can return.
    func push(_ newRoute: AppRoute) {
        history.append(storedRoute)
        route = newRoute
    }

    /// Return to the previous screen, or the feed if there's no history.
    func back() {
        if let previous = history.popLast() {
            route = previous
        } else {
            showFeed()
        }
    }

    /// Jump to a route with an explicit history (used after submit so Back from
    /// the detail screen lands on the feed, not the consumed review/preview).
    func reset(to newRoute: AppRoute, history newHistory: [AppRoute] = []) {
        history = newHistory
        route = newRoute
    }

    func showProjectPicker() {
        history.removeAll()
        route = .projectPicker
    }

    func showFeed() {
        history.removeAll()
        route = .feed
    }
}
