import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var scheduler: Scheduler
    @ObservedObject private var log = Log.shared
    @ObservedObject private var calls = Scheduler.shared.calls
    @AppStorage("callerName") private var callerName = "Unknown"
    @State private var delay: TimeInterval = 60
    @State private var useTime = false
    @State private var time = Date().addingTimeInterval(15 * 60)

    private let delays: [(String, TimeInterval)] = [
        ("10 s", 10), ("1 min", 60), ("4 min", 240), ("10 min", 600), ("30 min", 1800), ("60 min", 3600),
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Caller") {
                    TextField("Name shown on the call screen", text: $callerName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }
                Section("When") {
                    Toggle("At a set time", isOn: $useTime)
                    if useTime {
                        DatePicker("Time", selection: $time, displayedComponents: [.hourAndMinute])
                    } else {
                        Picker("In", selection: $delay) {
                            ForEach(delays, id: \.1) { Text($0.0).tag($0.1) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                Section {
                    if let date = scheduler.fireDate {
                        TimelineView(.periodic(from: .now, by: 1)) { ctx in
                            let left = max(0, Int(date.timeIntervalSince(ctx.date)))
                            Text(String(format: "Rings in %d:%02d", left / 60, left % 60))
                                .font(.title2.monospacedDigit())
                        }
                        Button("Cancel", role: .destructive) { scheduler.cancel() }
                    } else {
                        Button("Schedule") {
                            let date = useTime ? nextOccurrence(of: time) : Date().addingTimeInterval(delay)
                            scheduler.schedule(at: date, name: callerName)
                        }
                        .font(.title3.bold())
                    }
                    if calls.inCall {
                        Button("Hang up", role: .destructive) { calls.hangUp() }
                    }
                }
                Section {
                    ForEach(Array(log.lines.enumerated()), id: \.offset) { Text($0.element).font(.caption.monospaced()) }
                } header: {
                    HStack {
                        Text("Log")
                        Spacer()
                        Button("Clear") { log.clear() }.font(.caption)
                    }
                }
            }
            .navigationTitle("Call")
        }
    }

    /// The chosen hour and minute today, or tomorrow if that time has passed.
    private func nextOccurrence(of t: Date) -> Date {
        let cal = Calendar.current
        let hm = cal.dateComponents([.hour, .minute], from: t)
        return cal.nextDate(after: Date(), matching: hm, matchingPolicy: .nextTime) ?? t
    }
}
