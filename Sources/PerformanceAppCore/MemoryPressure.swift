import Foundation

/// The memory-pressure state macOS itself reports, as read from
/// `kern.memorystatus_vm_pressure_level` — the same signal Activity Monitor's
/// pressure graph is coloured by. Used memory alone misleads on macOS, where
/// RAM filled with cache is normal; pressure says whether the system is
/// actually short.
public enum MemoryPressure: Equatable, CaseIterable {
    case normal, warning, critical

    /// Maps the raw kernel level (1 normal, 2 warning, 4 critical).
    ///
    /// Anything that is not a recognised warning or critical value reads as
    /// normal, the same choice the sampler makes when the sysctl is missing:
    /// a monitor that invents pressure is worse than one that misses it.
    /// Critical is `>= 4`, matching `SystemVerdict`.
    public init(kernelLevel level: Int) {
        switch level {
        case 4...:  self = .critical
        case 2...3: self = .warning
        default:    self = .normal
        }
    }

    /// The menu-bar severity this state is drawn with, so pressure shares the
    /// orange/red alert colours of the threshold-coloured metrics.
    public var severity: ThresholdSeverity {
        switch self {
        case .normal:   .normal
        case .warning:  .warning
        case .critical: .critical
        }
    }

    /// Stable English identifier, used in the JSON snapshot. Never localized.
    public var identifier: String {
        switch self {
        case .normal:   "normal"
        case .warning:  "warning"
        case .critical: "critical"
        }
    }
}
