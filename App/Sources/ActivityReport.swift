import Foundation

/// The Activity log as plain text, ready to share when a buzz fails.
enum ActivityReport {
    /// `lines` are oldest first.
    static func text(lines: [String], result: String?, version: String, build: String,
                     system: String, device: String) -> String {
        var report = ["AirBuzz \(version) (\(build))", "\(device), \(system)"]
        if let result { report.append("Last result: \(result)") }
        report.append("")
        report += lines.isEmpty ? ["No activity yet"] : lines
        return report.joined(separator: "\n")
    }
}

#if canImport(UIKit)
import UIKit

extension ActivityReport {
    /// The hardware identifier, such as iPhone18,1.
    private static var hardware: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    @MainActor static func current(_ status: AirStatus) -> String {
        let info = Bundle.main.infoDictionary
        return text(
            lines: status.lines.map { "\($0.date.formatted(date: .omitted, time: .standard))  \($0.text)" },
            result: status.lastResult,
            version: info?["CFBundleShortVersionString"] as? String ?? "?",
            build: info?["CFBundleVersion"] as? String ?? "?",
            system: "iOS \(UIDevice.current.systemVersion)",
            device: hardware)
    }
}
#endif
