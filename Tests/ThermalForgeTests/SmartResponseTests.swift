//
//  SmartResponseTests.swift
//  ThermalForge
//
//  The Smart profile's reaction-speed rules (SmartResponse), hardware-free.
//

import Testing

@testable import ThermalForgeCore

@Suite("Smart response tuning")
struct SmartResponseTests {

    @Test("One hot reading doesn't skip the sustained-trigger wait; a hot second does")
    func sustainedTriggerBypass() {
        #expect(!SmartResponse.skipsSustainedTrigger(secondsHot: 0))
        #expect(!SmartResponse.skipsSustainedTrigger(secondsHot: 0.1))
        #expect(SmartResponse.skipsSustainedTrigger(secondsHot: 1))
    }

    @Test("A single spike barely moves the rolling average, and old readings drop out")
    func rollingAverage() {
        var average = RollingAverage(capacity: 20)
        #expect(average.average == 0)
        for _ in 0..<19 { average.add(55) }
        average.add(75)
        #expect(average.average == 56)
        for _ in 0..<20 { average.add(60) }
        #expect(average.average == 60)
    }

    @Test("The override re-check accepts only fans held at max")
    func overrideRecheck() {
        func fan(_ target: Int, _ mode: String) -> ThermalStatus.FanStatus {
            .init(index: 0, actualRPM: 3000, targetRPM: target, minRPM: 2000, maxRPM: 6000, mode: mode)
        }
        #expect(ThermalMonitor.fansHeldAtMax([fan(6000, "manual"), fan(6000, "manual")]))
        #expect(!ThermalMonitor.fansHeldAtMax([fan(6000, "manual"), fan(3000, "manual")]))
        #expect(!ThermalMonitor.fansHeldAtMax([fan(6000, "system")]))
    }

    @Test("Ramp-up keeps the profile's own rate when cool and steady")
    func rampMultiplierFloor() {
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 55, rate: 0) == 1)
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 65, rate: 0) == 1)
        // Cooling never slows the ramp below the profile's rate.
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 40, rate: -2) == 1)
    }

    @Test("Ramp-up speeds up with temperature or heating rate, and is capped")
    func rampMultiplierBoost() {
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 75, rate: 0) == 2.5)
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 85, rate: 0) == SmartResponse.maxRampMultiplier)
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 55, rate: 3) == SmartResponse.maxRampMultiplier)
        #expect(SmartResponse.rampUpMultiplier(peakTemp: 120, rate: 9) == SmartResponse.maxRampMultiplier)
    }

    @Test("A ramp-up starts from the fan's minimum, never from below it")
    func rampBase() {
        #expect(SmartResponse.rampUpBase(lastApplied: 0, minPercent: 0.3) == 0.3)
        #expect(SmartResponse.rampUpBase(lastApplied: 0.5, minPercent: 0.3) == 0.5)
    }
}
