import Foundation

/// A failed buzz or read, with the text shown to the user.
struct AirFailure: LocalizedError, Sendable {
    enum Kind: Sendable {
        /// The band is out of range or not connected: on the charger, left at home.
        case unreachable
        case other
    }

    let message: String
    var kind: Kind = .other
    var errorDescription: String? { message }

    /// The link did not come up in time. A band that never connected is away; one that
    /// connected and then stalled is a fault worth reporting.
    static func linkTimeout(connected: Bool) -> AirFailure {
        connected ? AirFailure(message: "The band connected but its tracker service did not open. Try again.") : notFound
    }

    static let notFound = AirFailure(message: "No Fitbit Air found. Keep the band nearby and try again.", kind: .unreachable)
}
