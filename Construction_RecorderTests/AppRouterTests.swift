import Foundation
import Testing
@testable import Construction_Recorder

@MainActor
struct AppRouterTests {
    @Test func pushAndBackWalkTheHistory() {
        let router = AppRouter()
        router.showFeed()                    // root
        router.push(.settings)
        if case .settings = router.route {} else { Issue.record("expected settings") }

        router.back()                        // -> feed
        if case .feed = router.route {} else { Issue.record("expected feed after back") }

        router.back()                        // no history -> stays at feed root
        if case .feed = router.route {} else { Issue.record("expected feed when history empty") }
    }

    @Test func showFeedClearsHistorySoBackStaysAtRoot() {
        let router = AppRouter()
        router.push(.settings)
        router.showFeed()                    // root reset clears history
        router.back()
        if case .feed = router.route {} else { Issue.record("expected feed root after reset") }
    }

    @Test func resetSeedsHistorySoBackLandsThere() {
        let router = AppRouter()
        let rfi = RFI(subject: "S", question: "Q", status: .awaitingResponse)
        router.reset(to: .detail(rfi), history: [.feed])
        router.back()
        if case .feed = router.route {} else { Issue.record("expected feed after detail back") }
    }

    @Test func previewRoutePreservesDraftForPreSubmitReview() {
        let rfi = RFI(
            subject: "Rebar conflict",
            question: "Confirm rebar adjustment before pour.",
            status: .draft,
            dueDate: Date(),
            rfiManager: "Nora Kim",
            assignees: "Elena Voss"
        )
        let route = AppRoute.preview(rfi)

        if case .preview(let routedRFI) = route {
            #expect(routedRFI.localID == rfi.localID)
            #expect(routedRFI.status == .draft)
        } else {
            Issue.record("Expected preview route")
        }
    }
}
