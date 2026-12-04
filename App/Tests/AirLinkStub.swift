/// Stands in for the Bluetooth link so the intent can run on a Mac.
final class AirLink: Sendable {
    static let shared = AirLink()
    func buzz(_ mode: BuzzMode = .single) async throws -> Int { 2 }
}
