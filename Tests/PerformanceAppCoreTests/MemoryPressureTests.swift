import Testing
@testable import PerformanceAppCore

@Suite("MemoryPressure")
struct MemoryPressureTests {

    @Test func kernelLevelOneIsNormal() {
        #expect(MemoryPressure(kernelLevel: 1) == .normal)
    }

    @Test func kernelLevelTwoIsWarning() {
        #expect(MemoryPressure(kernelLevel: 2) == .warning)
    }

    @Test func kernelLevelFourIsCritical() {
        #expect(MemoryPressure(kernelLevel: 4) == .critical)
    }

    /// Zero, negatives and other junk must never raise an alarm.
    @Test func unknownLowLevelsReadAsNormal() {
        #expect(MemoryPressure(kernelLevel: 0) == .normal)
        #expect(MemoryPressure(kernelLevel: -1) == .normal)
    }

    @Test func levelsAboveCriticalStayCritical() {
        #expect(MemoryPressure(kernelLevel: 8) == .critical)
    }

    @Test func severityFollowsState() {
        #expect(MemoryPressure.normal.severity == .normal)
        #expect(MemoryPressure.warning.severity == .warning)
        #expect(MemoryPressure.critical.severity == .critical)
    }

    /// The JSON snapshot's values predate this type; they must not change.
    @Test func identifiersMatchSnapshotFormat() {
        #expect(MemoryPressure.normal.identifier == "normal")
        #expect(MemoryPressure.warning.identifier == "warning")
        #expect(MemoryPressure.critical.identifier == "critical")
    }
}
