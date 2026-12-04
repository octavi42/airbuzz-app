import SwiftUI
import UIKit

struct AutomationGuide: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var method: SetupGuide.Method
    @State private var app: String
    @State private var copied = false

    init(method: SetupGuide.Method = SetupGuide.defaultMethod, app: String = SetupGuide.anyApp) {
        _method = State(initialValue: method)
        _app = State(initialValue: app)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Picker("How", selection: $method) {
                        ForEach(SetupGuide.Method.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Text(method == .steps
                         ? "Make a Shortcuts automation that runs Buzz My Air. Do this once per app."
                         : "AirBuzz copies a ready prompt. In Shortcuts, paste it into Describe a shortcut. Do this once per app.")
                        .foregroundStyle(.secondary)

                    HStack {
                        Text("App")
                        Spacer()
                        Picker("App", selection: $app) {
                            ForEach(SetupGuide.apps, id: \.self) { Text($0).tag($0) }
                        }
                        .tint(.primary)
                    }

                    if method == .steps { steps } else { prompt }
                }
                .padding(24)
                .animation(.easeOut(duration: 0.2), value: method)
            }
            .navigationTitle("Buzz on notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) { actionButton }
            .onChange(of: app) { copied = false }
            .onChange(of: method) { copied = false }
        }
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(SetupGuide.steps(for: app).enumerated()), id: \.offset) { index, step in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(index + 1)")
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .frame(width: 26, height: 26)
                        .background(.quaternary.opacity(0.5), in: .circle)
                    Text(step)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 16))
    }

    private var prompt: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(SetupGuide.prompt(for: app))
                .font(.body)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 16))
                .textSelection(.enabled)
            Text("If that does not make the automation, use Step by step.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var actionLabel: (String, String) {
        switch method {
        case .steps: ("Open Shortcuts", "arrow.up.forward.app")
        case .prompt: copied ? ("Copied, paste it in Shortcuts", "checkmark") : ("Copy prompt and open Shortcuts", "doc.on.doc")
        }
    }

    private var actionButton: some View {
        Button { act() } label: {
            Label(actionLabel.0, systemImage: actionLabel.1)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(colors: [Color.inkTop, Color.ink], startPoint: .top, endPoint: .bottom),
                    in: .capsule)
                .overlay(Capsule().strokeBorder(.white.opacity(0.12), lineWidth: 1))
                .shadow(color: .black.opacity(0.18), radius: 12, y: 6)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
        .animation(.easeOut(duration: 0.25), value: copied)
    }

    private func act() {
        switch method {
        case .steps:
            if let url = URL(string: "shortcuts://") { openURL(url) }
        case .prompt:
            UIPasteboard.general.string = SetupGuide.prompt(for: app)
            copied = true
            if let url = URL(string: "shortcuts://create-shortcut") { openURL(url) }
        }
    }
}
