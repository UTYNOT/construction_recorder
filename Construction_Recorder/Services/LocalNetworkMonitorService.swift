import Foundation
import Network

actor LocalNetworkMonitorService: NetworkMonitor {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.obli.network-monitor")
    private var latestStatus: NWPath.Status = .requiresConnection
    private var didStart = false
    private var continuations: [UUID: AsyncStream<Bool>.Continuation] = [:]

    var isReachable: Bool {
        get async {
            startIfNeeded()
            return latestStatus == .satisfied
        }
    }

    func reachabilityUpdates() -> AsyncStream<Bool> {
        startIfNeeded()

        return AsyncStream { continuation in
            let id = UUID()
            continuations[id] = continuation
            continuation.yield(latestStatus == .satisfied)
            continuation.onTermination = { [weak self] _ in
                Task {
                    await self?.removeContinuation(id)
                }
            }
        }
    }

    private func startIfNeeded() {
        guard !didStart else { return }
        didStart = true

        monitor.pathUpdateHandler = { [weak self] path in
            Task {
                await self?.update(status: path.status)
            }
        }
        monitor.start(queue: queue)
    }

    private func update(status: NWPath.Status) {
        latestStatus = status
        let isReachable = status == .satisfied
        continuations.values.forEach { $0.yield(isReachable) }
    }

    private func removeContinuation(_ id: UUID) {
        continuations[id] = nil
    }
}
