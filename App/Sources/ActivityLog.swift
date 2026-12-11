import SwiftUI

/// The Activity sheet: newest line first, with the whole log one tap from the share sheet.
struct ActivityLog: View {
    let status: AirStatus
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(status.lines.reversed()) { line in
                Text(line.text).font(.caption.monospaced()).textSelection(.enabled)
            }
            .overlay {
                if status.lines.isEmpty { ContentUnavailableView("No activity yet", systemImage: "list.bullet") }
            }
            .navigationTitle("Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ShareLink(item: ActivityReport.current(status)) { Label("Share", systemImage: "square.and.arrow.up") }
                        .disabled(status.lines.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
