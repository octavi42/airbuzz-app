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

    static let notFound = AirFailure(message: "No Fitbit Air found. Keep the band nearby and try again.", kind: .unreachable)
}
