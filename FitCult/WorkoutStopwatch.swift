import Foundation

struct WorkoutStopwatch {
    private(set) var started: ContinuousClock.Instant?
    private var accumulated: Duration = .zero

    mutating func resume(at now: ContinuousClock.Instant) {
        if started == nil { started = now }
    }

    mutating func pause(at now: ContinuousClock.Instant) {
        accumulated = elapsed(at: now)
        started = nil
    }

    func elapsed(at now: ContinuousClock.Instant) -> Duration {
        accumulated + (started.map { $0.duration(to: now) } ?? .zero)
    }
}
