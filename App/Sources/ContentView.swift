import SwiftUI

struct ContentView: View {
    @State private var status = AirStatus.shared
    @State private var running = false
    @AppStorage(BuzzMode.storageKey) private var mode: BuzzMode = .single
    @State private var showSetup = false
    @State private var showLog = false
    @State private var showTimer = false
    @State private var timer = BuzzTimer.shared
    @State private var taps = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemBackground).ignoresSafeArea()
                if showTimer {
                    TimerView { setTimer(shown: false) }.transition(Self.fade)
                } else {
                VStack(spacing: 0) {
                    StatusPill(status: status).padding(.top, 8)

                    Spacer()

                    PulseButton(running: running, trigger: taps, reduceMotion: reduceMotion) {
                        taps += 1
                        run(read: false)
                    }

                    lastResult
                        .frame(height: 48)
                        .padding(.top, 24)

                    Spacer()

                    ModePicker(mode: $mode).padding(.bottom, 20)
                    HStack(spacing: 10) {
                        timerButton
                        notificationsButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity)
                .transition(Self.fade)
                }
            }
            .navigationTitle(showTimer ? "Timer" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if showTimer {
                        Button("Close", systemImage: "xmark") { setTimer(shown: false) }
                    } else {
                    Menu {
                        Button("Read strength", systemImage: "gauge.with.dots.needle.33percent") { run(read: true) }
                            .disabled(running)
                        Button("Activity", systemImage: "list.bullet") { showLog = true }
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                    }
                }
            }
            .sheet(isPresented: $showSetup) { AutomationGuide() }
            .sheet(isPresented: $showLog) { ActivityLog(status: status) }
            .sensoryFeedback(.impact(weight: mode == .double ? .heavy : .medium), trigger: taps)
        }
    }

    /// Both screens cross-fade at the same time.
    private static let fade = AnyTransition.opacity.animation(.easeInOut(duration: 0.3))

    private func setTimer(shown: Bool) {
        withAnimation { showTimer = shown }
    }

    @ViewBuilder private var lastResult: some View {
        Group {
            if running {
                Text(status.status)
                    .foregroundStyle(.secondary)
                    .contentTransition(.opacity)
            } else if let result = status.lastResult {
                VStack(spacing: 3) {
                    Text(result).font(.callout.weight(.medium))
                    if let seconds = status.lastSeconds {
                        Text("\(seconds, format: .number.precision(.fractionLength(1))) s")
                            .font(.caption).foregroundStyle(.tertiary).monospacedDigit()
                    }
                }
            } else {
                Text("Tap to buzz your band").foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .multilineTextAlignment(.center)
        .transition(.opacity.combined(with: .offset(y: 4)))
        .animation(.easeOut(duration: 0.25), value: running)
        .animation(.easeOut(duration: 0.25), value: status.lastResult)
    }

    private var notificationsButton: some View {
        Button { showSetup = true } label: {
            Label("Buzz on notifications", systemImage: "bell.badge")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(.quaternary.opacity(0.5), in: .capsule)
                .overlay(Capsule().strokeBorder(.quaternary, lineWidth: 1))
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private var timerButton: some View {
        Button { setTimer(shown: true) } label: {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                if timer.running {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(BuzzTimer.label(timer.remaining(at: context.date))).monospacedDigit()
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(timer.running ? Color(.systemBackground) : .primary)
            .padding(.horizontal, 18)
            .frame(minWidth: 52, minHeight: 50)
            .background(timer.running ? AnyShapeStyle(Color.primary) : AnyShapeStyle(.quaternary.opacity(0.5)), in: .capsule)
            .overlay(Capsule().strokeBorder(.quaternary, lineWidth: 1))
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .accessibilityLabel("Timer")
    }

    private func run(read: Bool) {
        guard !running else { return }
        running = true
        Task {
            defer { running = false }
            do {
                if read { _ = try await AirLink.shared.readIntensity() }
                else { _ = try await AirLink.shared.buzz(mode) }
            } catch {
                // AirLink publishes the readable error and completion time.
            }
        }
    }
}

// MARK: - Hero buzz button (the AirBuzz mark)

private struct PulseButton: View {
    let running: Bool
    let trigger: Int
    let reduceMotion: Bool
    let action: () -> Void

    @State private var tapTimes: [Date] = []
    @State private var runStart: Date?
    @State private var runEnd: Date?

    var body: some View {
        Button(action: action) {
            PillField(tapTimes: tapTimes, runStart: runStart, runEnd: runEnd, reduceMotion: reduceMotion)
                .frame(width: 360, height: 360)
                .contentShape(Circle().inset(by: 70))
        }
        .buttonStyle(PressableStyle(scale: 0.96))
        .disabled(running)
        .accessibilityLabel("Test buzz")
        .onChange(of: trigger) {
            let now = Date()
            tapTimes = tapTimes.filter { now.timeIntervalSince($0) < 2 } + [now]
        }
        .onChange(of: running) { _, isRunning in
            if isRunning { runStart = Date(); runEnd = nil } else { runEnd = Date() }
        }
    }
}

// MARK: - Vibration picker

private struct ModePicker: View {
    @Binding var mode: BuzzMode

    var body: some View {
        Menu {
            Picker("Vibration", selection: $mode) {
                ForEach(BuzzMode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        } label: {
            HStack(spacing: 12) {
                ModeGlyph(mode: mode)
                    .frame(width: 34, height: 34)
                    .background(.background, in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.title).font(.subheadline.weight(.semibold))
                    Text(mode.detail).font(.caption).foregroundStyle(.secondary)
                }
                .contentTransition(.opacity)
                Spacer()
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
            }
            .foregroundStyle(.primary)
            .padding(.leading, 10).padding(.trailing, 18).padding(.vertical, 9)
            .background(.quaternary.opacity(0.5), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .tint(.primary)
        .padding(.horizontal, 24)
        .accessibilityLabel("Vibration")
        .accessibilityValue("\(mode.title), \(mode.detail)")
    }
}

/// Draws a mode's write pattern: one bar per message, hollow when nothing changes.
private struct ModeGlyph: View {
    let mode: BuzzMode

    var body: some View {
        ZStack(alignment: .leading) {
            ForEach(Array(mode.bars.enumerated()), id: \.offset) { _, bar in
                Group {
                    if bar.filled { Capsule().fill(.primary) } else { Capsule().strokeBorder(.primary, lineWidth: 1.5) }
                }
                .frame(width: 5, height: 16)
                .offset(x: bar.offset)
            }
        }
        .frame(width: (mode.bars.last?.offset ?? 0) + 5, height: 16, alignment: .leading)
    }
}

// MARK: - Status pill

private struct StatusPill: View {
    let status: AirStatus

    private var state: (String, Color) {
        if !status.bluetoothOn { return (status.bluetooth, .red) }
        if status.linked { return ("Fitbit Air ready", .green) }
        if status.bandFound { return ("Connecting", .orange) }
        return ("Looking for Fitbit Air", .secondary)
    }

    private var busy: Bool { status.bluetoothOn && !status.linked }

    var body: some View {
        let (text, color) = state
        HStack(spacing: 8) {
            ZStack {
                if busy {
                    Circle()
                        .stroke(color, lineWidth: 1.5)
                        .frame(width: 9, height: 9)
                        .phaseAnimator([false, true]) { ring, phase in
                            ring.scaleEffect(phase ? 2.4 : 1).opacity(phase ? 0 : 0.7)
                        } animation: { _ in .easeOut(duration: 1.1) }
                }
                Circle().fill(color).frame(width: 9, height: 9)
            }
            .frame(width: 9, height: 9)

            Text(text)
                .font(.subheadline.weight(.medium))
                .contentTransition(.opacity)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.quaternary.opacity(0.5), in: .capsule)
        .animation(.easeOut(duration: 0.3), value: text)
    }
}

// MARK: - Activity log

private struct ActivityLog: View {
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
