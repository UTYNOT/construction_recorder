import Foundation
import Observation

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
    var route: AppRoute = .login

    func showProjectPicker() {
        route = .projectPicker
    }

    func showFeed() {
        route = .feed
    }
}
