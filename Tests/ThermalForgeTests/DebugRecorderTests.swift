//
//  DebugRecorderTests.swift
//  ThermalForge
//

import Foundation
import Testing

@testable import ThermalForgeCore

@Suite("Test-data recorder")
struct DebugRecorderTests {

    private func status(_ temperatures: [String: Float]) -> ThermalStatus {
        ThermalStatus(
            fans: [.init(index: 0, actualRPM: 3000, targetRPM: 3100, minRPM: 2317, maxRPM: 6550, mode: "manual")],
            temperatures: temperatures)
    }

    @Test("One row a second, columns stay lined up, and it stops at the limit")
    func recordsRows() throws {
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("recorder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let recorder = try DebugRecorder(base: base, files: UserFiles(owner: nil), now: start)
        let both = status(["Tp04": 70.25, "TCMb": 82])

        #expect(try recorder.record(both, profile: "smart", state: .idle, changesOn: true, now: start))
        // Half a second later: accepted, but not written.
        #expect(try recorder.record(both, profile: "smart", state: .idle, changesOn: true,
                                    now: start.addingTimeInterval(0.5)))
        // A sensor that can't be read leaves its cell empty.
        #expect(try recorder.record(status(["Tp04": 71]), profile: "smart", state: .safetyOverride,
                                    changesOn: false, now: start.addingTimeInterval(1)))
        #expect(try !recorder.record(both, profile: "smart", state: .idle, changesOn: true,
                                     now: start.addingTimeInterval(DebugRecorder.maxDuration)))
        recorder.stop()

        let lines = try String(contentsOf: recorder.url, encoding: .utf8).split(separator: "\n")
        try #require(lines.count == 3)
        #expect(lines[0] == "timestamp,version,romans_changes,profile,state,fan0_rpm,fan0_target,fan0_min,fan0_max,fan0_mode,TCMb,Tp04")
        #expect(lines[1].contains(",on,smart,idle,3000,3100,2317,6550,manual,82.0,"))
        #expect(lines[2].hasSuffix(",off,smart,safety,3000,3100,2317,6550,manual,,71.0"))
    }
}
