import Foundation

/// Aggregates raw mood entries into per-day or per-week averages for plotting.
///
/// Pure domain logic — no dependencies on views or the persistence layer. Both aggregation
/// functions accept the calendar to use, so tests can pin a deterministic time zone.
public enum MoodDataAggregator {
    /// One aggregated data point ready for plotting: a mood/flavour pair anchored at a day index and calendar date.
    public struct DataPoint {
        public var dayIndex: Int
        public var mood: Double
        public var flavour: Double
        public var date: Date
        /// For a weekly point, its lowest and highest day (each day's own average); nil for a daily point.
        public var low: Double? = nil
        public var high: Double? = nil

        public init(dayIndex: Int, mood: Double, flavour: Double, date: Date, low: Double? = nil, high: Double? = nil) {
            self.dayIndex = dayIndex
            self.mood = mood
            self.flavour = flavour
            self.date = date
            self.low = low
            self.high = high
        }
    }

    /// Computes one averaged data point per day in `days`, skipping days with no entries.
    /// The returned `dayIndex` matches the position in the `days` array.
    public static func dailyAverages(entries: [MoodEntry], days: [Date], calendar: Calendar = .current) -> [DataPoint] {
        let grouped = groupByDay(entries: entries, calendar: calendar)
        return days.enumerated().compactMap { index, day in
            let key = calendar.startOfDay(for: day)
            guard let dayEntries = grouped[key], !dayEntries.isEmpty else { return nil }
            let count = Double(dayEntries.count)
            return DataPoint(
                dayIndex: index,
                mood: dayEntries.reduce(0) { $0 + $1.mood } / count,
                flavour: dayEntries.reduce(0) { $0 + $1.flavour } / count,
                date: day
            )
        }
    }

    /// Aggregates entries into fixed 7-day chunks across `days`, placing each averaged point at the chunk's midpoint index,
    /// with the chunk's lowest and highest day. Used by the year-scale diagram.
    public static func weeklyAverages(entries: [MoodEntry], days: [Date], calendar: Calendar = .current) -> [DataPoint] {
        let grouped = groupByDay(entries: entries, calendar: calendar)
        var points: [DataPoint] = []
        let chunkSize = 7
        let chunkCount = days.count / chunkSize

        for chunk in 0..<chunkCount {
            let startIdx = chunk * chunkSize
            let midIdx = startIdx + chunkSize / 2
            var moodSum = 0.0
            var flavourSum = 0.0
            var count = 0.0
            var dayMoods: [Double] = []

            for i in startIdx..<(startIdx + chunkSize) {
                let key = calendar.startOfDay(for: days[i])
                if let dayEntries = grouped[key], !dayEntries.isEmpty {
                    for e in dayEntries {
                        moodSum += e.mood
                        flavourSum += e.flavour
                        count += 1
                    }
                    dayMoods.append(dayEntries.reduce(0) { $0 + $1.mood } / Double(dayEntries.count))
                }
            }

            if count > 0 {
                points.append(DataPoint(
                    dayIndex: midIdx,
                    mood: moodSum / count,
                    flavour: flavourSum / count,
                    date: days[midIdx],
                    low: dayMoods.min(),
                    high: dayMoods.max()
                ))
            }
        }
        return points
    }

    /// Groups entries by their calendar day (start-of-day date), used by both aggregators for O(1) day lookups.
    private static func groupByDay(entries: [MoodEntry], calendar: Calendar) -> [Date: [MoodEntry]] {
        Dictionary(grouping: entries) { $0.day(in: calendar) }
    }
}
