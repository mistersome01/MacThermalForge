/// Limits how fast a curve profile slows the fan down.
///
/// Changes of `minStep` or less aren't sent to the fan. A gentle profile's step for one
/// 100 ms tick can be smaller than that, so its steps are added up until they are big
/// enough to send. Without this the fan would never slow down.
struct RampDownLimiter {
    /// Changes this small or smaller (as a share of maximum speed) aren't sent to the fan.
    static let minStep: Float = 0.002

    private var ticks: Float = 0

    /// Call when a new speed is sent, or when the fan shouldn't be slowing down.
    mutating func reset() { ticks = 0 }

    /// The speed to aim for this tick: towards `target`, no faster than `perTick` on average.
    mutating func limit(target: Float, last: Float, perTick: Float) -> Float {
        guard perTick > 0 else { return last }
        // Stop adding up once the step is big enough to send, so time spent close to the
        // target can't turn into a sudden drop later.
        if perTick * ticks <= Self.minStep { ticks += 1 }
        return max(target, last - perTick * ticks)
    }
}
