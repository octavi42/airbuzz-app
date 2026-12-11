/// Stands in for the Bluetooth link. Set `failure` to make the next buzz throw.
final class AirLink: Sendable {
    static let shared = AirLink()
    nonisolated(unsafe) static var failure: (any Error)?
    func buzz(_ mode: BuzzMode = .single) async throws -> Int {
        if let failure = Self.failure { throw failure }
        return 2
    }
}
