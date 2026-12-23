import SwiftUI
import SwingCore

/// The small card shown when hovering a dot on the diagram: the day's mood and tags, a line when the day stands
/// out ("Lowest since 26 Oct", or "As low as 24 Aug" when an earlier day matched it), and whether it's a favourite. On the year scale a dot is a week: its average and its lowest and highest day.
struct DayHoverCard: View {
    let date: Date
    /// On the year scale a dot is a week's average.
    let isWeek: Bool
    let mood: Double
    let flavour: Double
    /// The week's lowest and highest day, on the year scale.
    var low: Double? = nil
    var high: Double? = nil
    let label: String
    var tags: [MoodTag] = []
    var record: DayRecord.Result? = nil
    var isFavourite = false

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM"
        return f
    }()

    private static let sinceFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM"
        return f
    }()

    private static let sinceFormatterWithYear: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(isWeek ? "Week of \(Self.dayFormatter.string(from: date))" : Self.dayFormatter.string(from: date))
                    .font(.system(size: 11, weight: .semibold))
                Spacer(minLength: 4)
                Text(MoodScale.format((mood * 10).rounded() / 10))
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                Text(label)
                    .font(.system(size: 11))
                    .foregroundStyle(MoodColor.color(mood: mood, flavour: flavour))
                    .lineLimit(1)
            }
            if isWeek, let low, let high {
                Text("Days from \(MoodScale.format(low)) to \(MoodScale.format(high))")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if !tags.isEmpty {
                MoodTagChips(tags: tags, fontSize: 10)
            }
            if let record {
                Text(recordText(record))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            if isFavourite {
                Label {
                    Text("Favourite")
                } icon: {
                    FavouriteStar()
                }
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.tankSurface))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(Color.white.opacity(0.15), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.3), radius: 8, y: 2)
    }

    /// "Lowest since 26 Oct", "As low as 24 Aug", "Highest since you started logging".
    private func recordText(_ record: DayRecord.Result) -> String {
        if let tie = record.tiedWith {
            return "\(record.kind == .lowest ? "As low as" : "As high as") \(shortDate(tie))"
        }
        let word = record.kind == .lowest ? "Lowest" : "Highest"
        guard let since = record.since else { return "\(word) since you started logging" }
        return "\(word) since \(shortDate(since))"
    }

    /// "24 Aug", with the year when it isn't the hovered day's.
    private func shortDate(_ day: Date) -> String {
        let sameYear = Calendar.current.isDate(day, equalTo: date, toGranularity: .year)
        return (sameYear ? Self.sinceFormatter : Self.sinceFormatterWithYear).string(from: day)
    }
}

#Preview {
    DayHoverCard(date: Date(), isWeek: false, mood: 3.6, flavour: 0.4, label: "dipping", tags: [.low, .foggy, .flat],
                 record: .init(kind: .lowest, since: Calendar.current.date(byAdding: .day, value: -20, to: Date()), tiedWith: nil),
                 isFavourite: true)
        .frame(width: 230)
        .padding()
}
