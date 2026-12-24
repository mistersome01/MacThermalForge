//
//  DebugRecorder.swift
//  ThermalForge
//
//  "Record test data" in the menu: one CSV row a second with the sensors, the fans,
//  the profile and whether Roman's changes are on, for tuning the fan response.
//  It records no app names, file names or anything else about the user, and nothing
//  leaves the Mac: the user sends the file themselves.
//

import Foundation

/// Not thread-safe: use from one thread (the app uses the main actor).
public final class DebugRecorder {
    /// Recording ends by itself after this long, so a forgotten one can't grow forever.
    public static let maxDuration: TimeInterval = 2 * 3600
    static let folder = UserDataLocation.appSupportComponents + ["test-recordings"]

    public let url: URL
    private let handle: FileHandle
    private let startedAt: Date
    private var lastRow: Date?
    private var sensorKeys: [String] = []

    /// Creates the file. `base` is the home folder; tests pass a temporary one.
    public init(base: URL = UserDataLocation.current.home,
                files: UserFiles = UserDataLocation.current.files,
                now: Date = Date()) throws {
        let stamp = Self.timestamp(now).replacingOccurrences(of: ":", with: "-")
        let name = "thermalforge-test-\(stamp).csv"
        handle = try files.createFile(base: base, Self.folder, name: name)
        url = Self.folder.reduce(base) { $0.appendingPathComponent($1, isDirectory: true) }
            .appendingPathComponent(name)
        startedAt = now
    }

    /// Add a row if a second has passed since the last one. Returns false once the
    /// recording has reached its maximum length. Throws if the file can't be written.
    public func record(_ status: ThermalStatus, profile: String, state: MonitorState,
                       changesOn: Bool, now: Date = Date()) throws -> Bool {
        guard now.timeIntervalSince(startedAt) < Self.maxDuration else { return false }
        // Updates arrive every ~0.5s; the slack keeps timer jitter from skipping rows.
        if let lastRow, now.timeIntervalSince(lastRow) < 0.9 { return true }

        if lastRow == nil {
            sensorKeys = status.temperatures.keys.sorted()
            var header = ["timestamp", "version", "romans_changes", "profile", "state"]
            for fan in status.fans {
                header += ["rpm", "target", "min", "max", "mode"].map { "fan\(fan.index)_\($0)" }
            }
            try write(header + sensorKeys)
        }
        lastRow = now

        var row = [Self.timestamp(now), ThermalForgeVersion.current, changesOn ? "on" : "off",
                   profile, Self.label(state)]
        for fan in status.fans {
            row += ["\(fan.actualRPM)", "\(fan.targetRPM)", "\(fan.minRPM)", "\(fan.maxRPM)", fan.mode]
        }
        // An unreadable sensor leaves an empty cell, so columns always line up.
        row += sensorKeys.map { key in status.temperatures[key].map { String(format: "%.1f", $0) } ?? "" }
        try write(row)
        return true
    }

    public func stop() {
        try? handle.close()
    }

    private func write(_ cells: [String]) throws {
        try handle.write(contentsOf: Data((cells.joined(separator: ",") + "\n").utf8))
    }

    private static func timestamp(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }

    private static func label(_ state: MonitorState) -> String {
        switch state {
        case .idle: return "idle"
        case .active: return "active"
        case .safetyOverride: return "safety"
        }
    }
}
