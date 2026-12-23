import SwiftUI

public extension EnvironmentValues {
    /// The logged period starts, for the PMDD lens's labels and period toggles.
    @Entry public var cycleCalendar = CycleCalendar.empty
}
