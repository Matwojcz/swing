import Foundation

/// A day marked by hand, such as a medication change or an appointment. Parked (Nov 2026): the app no longer shows,
/// adds or reads markers, but the `marker` table and the rows already made are kept so the idea can come back (see
/// NEXT_ACTIONS.md; the removed views and store are in git history). The MCP server still lists them.
public struct DiagramMarker: Identifiable, Codable, Equatable {
    public enum Kind: String, Codable {
        case medication, appointment, other
    }

    public var id: Int64?
    /// The marked day, `yyyy-MM-dd`, like `MoodEntry.localDate`.
    public var localDate: String
    public var label: String
    public var kind: Kind
}
