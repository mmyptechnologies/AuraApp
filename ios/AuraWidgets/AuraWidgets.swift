import ActivityKit
import SwiftUI
import WidgetKit

// Shared App Group identifier matching HomeWidgetBridge.iOSAppGroupId
private let auraAppGroupId = "group.com.aura.mindbodybalance.widgets"

struct AuraEntry: TimelineEntry {
    let date: Date
    let mode: String
    let circadian: String
    let isPlaying: Bool
    let timerText: String
}

struct AuraProvider: TimelineProvider {
    func placeholder(in context: Context) -> AuraEntry {
        AuraEntry(
            date: Date(),
            mode: "Focus",
            circadian: "Peak Flow",
            isPlaying: true,
            timerText: "25:00"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (AuraEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AuraEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 15, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry() -> AuraEntry {
        let defaults = UserDefaults(suiteName: auraAppGroupId)
        return AuraEntry(
            date: Date(),
            mode: defaults?.string(forKey: "aura_mode") ?? "Focus",
            circadian: defaults?.string(forKey: "aura_circadian") ?? "Peak Flow",
            isPlaying: defaults?.bool(forKey: "aura_playing") ?? false,
            timerText: defaults?.string(forKey: "aura_timer") ?? ""
        )
    }
}

struct AuraWidgetView: View {
    var entry: AuraEntry

    var body: some View {
        ZStack {
            Color.black
            VStack(alignment: .leading, spacing: 6) {
                Text("Λ U R Λ")
                    .font(.system(size: 10, weight: .medium))
                    .tracking(3.5)
                    .foregroundColor(Color(red: 0.72, green: 0.61, blue: 1.0))

                Spacer()

                Text(entry.mode)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(Color(red: 0.96, green: 0.95, blue: 1.0))

                Text(entry.circadian)
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 0.77, green: 0.71, blue: 0.99).opacity(0.65))

                if !entry.timerText.isEmpty {
                    Text(entry.timerText)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                } else {
                    Text(entry.isPlaying ? "Playing • Adaptive" : "Tap to enter")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
    }
}

struct AuraWidget: Widget {
    let kind: String = "AuraWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: AuraProvider()) { entry in
            if #available(iOS 17.0, *) {
                AuraWidgetView(entry: entry)
                    .containerBackground(.black, for: .widget)
            } else {
                AuraWidgetView(entry: entry)
            }
        }
        .configurationDisplayName("Aura State")
        .description("View your current Aura soundscape and circadian phase.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@available(iOS 16.1, *)
struct AuraSessionAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var mode: String
        var circadianPhase: String
        var endsAt: Date?
    }
    var sessionTitle: String
}

@available(iOS 16.1, *)
struct AuraLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AuraSessionAttributes.self) { context in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Λ U R Λ")
                        .font(.caption2)
                        .tracking(3)
                        .foregroundColor(Color(red: 0.72, green: 0.61, blue: 1.0))
                    Text(context.state.mode)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(context.state.circadianPhase)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.65))
                }
                Spacer()
                if let endsAt = context.state.endsAt {
                    Text(timerInterval: Date()...endsAt, countsDown: true)
                        .font(.system(.title3, design: .monospaced))
                        .foregroundColor(.white)
                }
            }
            .padding()
            .background(Color.black)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("Λ U R Λ")
                        .font(.caption2)
                        .foregroundColor(Color(red: 0.72, green: 0.61, blue: 1.0))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.mode)
                        .font(.caption)
                        .foregroundColor(.white)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.circadianPhase)
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.7))
                }
            } compactLeading: {
                Image(systemName: "waveform")
                    .foregroundColor(Color(red: 0.72, green: 0.61, blue: 1.0))
            } compactTrailing: {
                Text(context.state.mode)
                    .font(.caption2)
            } minimal: {
                Image(systemName: "waveform")
            }
        }
    }
}

@main
struct AuraWidgetBundle: WidgetBundle {
    var body: some Widget {
        AuraWidget()
        if #available(iOS 16.1, *) {
            AuraLiveActivityWidget()
        }
    }
}
