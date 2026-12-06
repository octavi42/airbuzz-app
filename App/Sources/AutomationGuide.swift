import SwiftUI
import UIKit

/// Pick what should buzz the band, watch how, then make the Shortcuts automation.
struct AutomationGuide: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var kind: SetupGuide.Kind
    @State private var method: SetupGuide.Method
    @State private var picks: [SetupGuide.Kind: [String]]
    @State private var copied = false
    @State private var showVideo = false
    @State private var showPicks = false

    init(kind: SetupGuide.Kind = .notifications, method: SetupGuide.Method = SetupGuide.defaultMethod) {
        _kind = State(initialValue: kind)
        _method = State(initialValue: method)
        _picks = State(initialValue: Dictionary(uniqueKeysWithValues: SetupGuide.Kind.allCases.map { ($0, $0.defaultPicks) }))
    }

    private var chosen: [String] { picks[kind] ?? [] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    KindPicker(kind: $kind)
                        .padding(.horizontal, -24)

                    Text(kind.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    pickSection

                    Picker("How", selection: $method) {
                        ForEach(SetupGuide.Method.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    if method == .steps { steps } else { prompt }
                }
                .padding(24)
                .animation(.easeOut(duration: 0.2), value: method)
                .animation(.easeOut(duration: 0.2), value: kind)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Buzz on your Air")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation(.snappy(duration: 0.28, extraBounce: 0.05)) { showVideo = true }
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel("How it looks")
                }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) { actionButton }
            .onChange(of: kind) { copied = false }
            .onChange(of: method) { copied = false }
            .onChange(of: picks) { copied = false }
        }
        .overlay { videoOverlay }
    }

    /// The tutorial video over a faded background, closed with the x or a tap outside.
    /// It stays mounted so opening it only animates, with no player to set up mid-animation.
    private var videoOverlay: some View {
        ZStack {
            Color.black.opacity(showVideo ? 0.55 : 0)
                .ignoresSafeArea()
                .onTapGesture { closeVideo() }
            GuideVideo(name: SetupGuide.video, width: 270)
                .overlay(alignment: .topTrailing) {
                    Button { closeVideo() } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(.white.opacity(0.18), in: .circle)
                    }
                    .accessibilityLabel("Close")
                    .offset(x: 44, y: -8)
                }
                .scaleEffect(showVideo ? 1 : 0.88)
                .opacity(showVideo ? 1 : 0)
        }
        .allowsHitTesting(showVideo)
        .accessibilityHidden(!showVideo)
    }

    private func closeVideo() {
        withAnimation(.snappy(duration: 0.22)) { showVideo = false }
    }

    @ViewBuilder private var pickSection: some View {
        switch kind.pick {
        case .several(let options):
            GuideSection(title: kind == .sounds ? "Sounds" : "Apps", detail: picksSummary, open: $showPicks) {
                FlowLayout(spacing: 8) {
                    ForEach(options, id: \.self) { option in
                        GuideChip(title: option, selected: chosen.contains(option)) { toggle(option) }
                    }
                }
            }
        case .person(let label, let placeholder):
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle(label)
                TextField(placeholder, text: personBinding)
                    .textInputAutocapitalization(kind == .email ? .never : .words)
                    .keyboardType(kind == .email ? .emailAddress : .default)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 14))
                Text(kind == .calls
                     ? "Leave empty to buzz on every call. A name buzzes only when the call shows that name."
                     : "Leave empty to buzz for everyone. Make one automation per person.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        case .none:
            EmptyView()
        }
    }

    private var picksSummary: String {
        switch chosen.count {
        case 0: "None"
        case 1...2: chosen.joined(separator: ", ")
        default: "\(chosen.prefix(2).joined(separator: ", ")) +\(chosen.count - 2)"
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text).font(.subheadline.weight(.semibold))
    }

    private var personBinding: Binding<String> {
        Binding(
            get: { picks[kind]?.first ?? "" },
            set: { picks[kind] = [$0] }
        )
    }

    private func toggle(_ option: String) {
        var list = chosen
        if let index = list.firstIndex(of: option) { list.remove(at: index) } else { list.append(option) }
        picks[kind] = list
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(SetupGuide.steps(for: kind, picks: chosen).enumerated()), id: \.offset) { index, step in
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
            Text(SetupGuide.prompt(for: kind, picks: chosen))
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 16))
                .textSelection(.enabled)
            Text("Shortcuts opens Describe a shortcut with this filled in. If the box is empty, paste it, it is on your clipboard. If that does not make the automation, use Step by step.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private var actionLabel: (String, String) {
        switch method {
        case .steps: kind == .sounds ? ("Open Sound Recognition", "ear") : ("Open Automations", "arrow.up.forward.app")
        case .prompt: copied ? ("Opened in Shortcuts", "checkmark") : ("Make it in Shortcuts", "wand.and.stars")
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
            let target = kind == .sounds ? "App-prefs:ACCESSIBILITY&path=SOUND_RECOGNITION" : "shortcuts://automations"
            if let url = URL(string: target) { openURL(url) }
        case .prompt:
            UIPasteboard.general.string = SetupGuide.prompt(for: kind, picks: chosen)
            copied = true
            if let url = SetupGuide.promptURL(SetupGuide.prompt(for: kind, picks: chosen)) { openURL(url) }
        }
    }
}
