import Testing
@testable import ThermalForgeCore

@Suite("Ramp-down limiter")
struct RampDownLimiterTests {
    /// Runs the same limit-then-send steps as the monitor's 100 ms tick.
    private func speeds(from start: Float, perSec: Float, seconds: Int, target: (Int) -> Float) -> [Float] {
        var limiter = RampDownLimiter(), last = start, out: [Float] = []
        for tick in 0..<(seconds * 10) {
            let wanted = target(tick)
            if wanted >= last { limiter.reset() }
            let next = wanted < last ? limiter.limit(target: wanted, last: last, perTick: perSec * 0.1) : last
            if abs(next - last) > RampDownLimiter.minStep { last = next; limiter.reset() }
            out.append(last)
        }
        return out
    }

    private var curves: [FanProfile] {
        (FanProfile.builtIn + [.smart, .smart2]).filter { !$0.curve.handsOff }
    }

    @Test("Every profile slows the fan down, at its own rate")
    func everyProfileSlowsDown() {
        for profile in curves {
            let rate = profile.curve.rampDownPerSec
            let last = speeds(from: 1, perSec: rate, seconds: 10) { _ in 0.35 }.last!
            #expect(abs(last - max(0.35, 1 - rate * 10)) < 0.004, "\(profile.name) ended at \(last)")
        }
    }

    @Test("Waiting near the target never saves up a bigger step")
    func noSavedUpJump() {
        for profile in curves {
            let perTick = profile.curve.rampDownPerSec * 0.1
            // 60 s wanting slightly less than now (too small to send), then much less.
            let s = speeds(from: 0.8, perSec: profile.curve.rampDownPerSec, seconds: 70) { $0 < 600 ? 0.799 : 0.35 }
            for (a, b) in zip(s, s.dropFirst()) {
                #expect(a - b <= max(perTick, RampDownLimiter.minStep + perTick) + 0.0001, "\(profile.name)")
            }
        }
    }
}
