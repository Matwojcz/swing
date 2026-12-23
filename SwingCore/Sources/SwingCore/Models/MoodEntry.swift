import Foundation

/// A single mood log — the domain model, with no dependency on the persistence library.
/// GRDB conformance lives in `Persistence/MoodEntry+GRDB.swift`.
public struct MoodEntry: Identifiable, Codable, Equatable {
    public var id: Int64?
    /// 0...10 in 0.1 steps (older entries are on a 0.5 grid), baseline (neutral) at 5.
    public var mood: Double
    /// 0...1, blends happy-hype (0) toward irritable-hype (1) above baseline.
    public var flavour: Double
    public var title: String?
    public var note: String?
    public var timestamp: Date
    /// The calendar day (`yyyy-MM-dd`) the entry belongs to, fixed at the wall-clock day it was logged.
    /// Unlike `timestamp`, it never shifts when the system time zone or DST changes. Empty only for
    /// rows inserted outside the app, which are backfilled from `timestamp` on first read.
    public var localDate: String
    /// AI mood tag names, stored as plain strings so a tag later dropped from the taxonomy can't stop the
    /// history from loading. Read them through `moodTags`.
    public var tags: [String]
    /// Model and prompt version that produced `tags`, or `manualTagVersion` when they were set by hand;
    /// nil means the entry has never been tagged or its tags are out of date.
    public var tagModelVersion: String?
    /// A day worth remembering, marked with the star. Found with the search word "favourite" or the star by the search field.
    public var isFavourite: Bool

    /// Stored in `tagModelVersion` for tags picked by hand, which "Auto-tag all" leaves alone.
    public static let manualTagVersion = "manual"

    /// Creates an entry; `localDate` defaults to the day of `timestamp` in the current time zone.
    public init(id: Int64?, mood: Double, flavour: Double, title: String? = nil, note: String? = nil,
         timestamp: Date, localDate: String? = nil, tags: [String] = [], tagModelVersion: String? = nil,
         isFavourite: Bool = false) {
        self.id = id
        self.mood = mood
        self.flavour = flavour
        self.title = title
        self.note = note
        self.timestamp = timestamp
        self.localDate = localDate ?? Self.localDateString(for: timestamp)
        self.tags = tags
        self.tagModelVersion = tagModelVersion
        self.isFavourite = isFavourite
    }

    /// The entry's tags that are still in the closed vocabulary, in stored order.
    public var moodTags: [MoodTag] { tags.compactMap(MoodTag.init(rawValue:)) }

    public var hasManualTags: Bool { tagModelVersion == Self.manualTagVersion }

    /// Formats the calendar day of `date` in `calendar` as `yyyy-MM-dd`.
    public static func localDateString(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 1, c.day ?? 1)
    }

    /// The entry's day as a start-of-day `Date` in `calendar`, taken from `localDate` so the day
    /// stays put when the system time zone changes. Used by every per-day grouping.
    public func day(in calendar: Calendar = .current) -> Date {
        let source = localDate.isEmpty ? Self.localDateString(for: timestamp, calendar: calendar) : localDate
        let parts = source.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return calendar.startOfDay(for: timestamp) }
        return calendar.startOfDay(for: date)
    }
}
