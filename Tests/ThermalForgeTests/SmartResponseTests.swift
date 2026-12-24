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

    @Test("The sustained-trigger wait is skipped only when already hot")
    func sustainedTriggerBypass() {
        #expect(!SmartResponse.skipsSustainedTrigger(peakTemp: 53))
        #expect(!SmartResponse.skipsSustainedTrigger(peakTemp: 74.9))
        #expect(SmartResponse.skipsSustainedTrigger(peakTemp: 75))
        #expect(SmartResponse.skipsSustainedTrigger(peakTemp: 96))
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
