import Foundation
import Testing
@testable import Construction_Recorder

struct AppRouterTests {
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
