/// Seam for a possible backend. SwiftData on the phone is the source of truth
/// today, and `isEnabled` is false. A sync client can adopt this without the
/// screens taking a dependency on the network.
protocol RemoteSyncing: Sendable {
    var isEnabled: Bool { get }
    func sync() async throws
}

struct NoRemoteSync: RemoteSyncing, Sendable {
    var isEnabled: Bool { false }

    func sync() async throws {}
}
