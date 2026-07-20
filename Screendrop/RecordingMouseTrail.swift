//
//  RecordingMouseTrail.swift
//  Screendrop
//

import AppKit
import Foundation

nonisolated enum RecordingMouseTrailActivationModifier: String, CaseIterable, Identifiable, Sendable {
    case shift
    case option
    case control
    case command

    static let defaultValue: Self = .shift

    var id: Self { self }

    var title: String {
        switch self {
        case .shift: "Shift"
        case .option: "Option"
        case .control: "Control"
        case .command: "Command"
        }
    }

    var symbol: String {
        switch self {
        case .shift: "⇧"
        case .option: "⌥"
        case .control: "⌃"
        case .command: "⌘"
        }
    }

    private var eventFlag: NSEvent.ModifierFlags {
        switch self {
        case .shift: .shift
        case .option: .option
        case .control: .control
        case .command: .command
        }
    }

    func isActive(in flags: NSEvent.ModifierFlags) -> Bool {
        flags.contains(eventFlag)
    }

    static func preferenceValue(_ rawValue: String?) -> Self {
        guard let rawValue, let modifier = Self(rawValue: rawValue) else {
            return defaultValue
        }
        return modifier
    }
}

nonisolated enum RecordingMouseTrailStyle {
    static let fadeDuration: TimeInterval = 0.65
    static let maximumPointCount = 180
    static let baseAlpha = 0.68

    static func opacity(sampleTime: TimeInterval, currentTime: TimeInterval) -> Double {
        let age = max(0, currentTime - sampleTime)
        return max(0, 1 - age / fadeDuration)
    }

    static func lineWidth(indicatorSize: Double, pixelScale: Double) -> Double {
        max(2, indicatorSize * max(1, pixelScale) * 0.12)
    }
}

nonisolated struct RecordingMouseTrailSample<Point: Sendable>: Sendable {
    let point: Point
    let time: TimeInterval
    let segmentID: Int
}

nonisolated struct RecordingMouseTrailTimeline<Point: Sendable>: Sendable {
    private(set) var points: [RecordingMouseTrailSample<Point>] = []
    private var activeSegmentByButton: [Int: Int] = [:]
    private var nextSegmentID = 0

    mutating func record(
        point: Point,
        time: TimeInterval,
        button: Int,
        isActive: Bool
    ) {
        prune(at: time)

        guard isActive else {
            end(button: button)
            return
        }

        let segmentID: Int
        if let activeSegmentID = activeSegmentByButton[button] {
            segmentID = activeSegmentID
        } else {
            nextSegmentID += 1
            segmentID = nextSegmentID
            activeSegmentByButton[button] = segmentID
        }

        points.append(RecordingMouseTrailSample(
            point: point,
            time: time,
            segmentID: segmentID
        ))
        if points.count > RecordingMouseTrailStyle.maximumPointCount {
            points.removeFirst(points.count - RecordingMouseTrailStyle.maximumPointCount)
        }
    }

    mutating func end(button: Int) {
        activeSegmentByButton.removeValue(forKey: button)
    }

    mutating func prune(at time: TimeInterval) {
        points.removeAll {
            time - $0.time >= RecordingMouseTrailStyle.fadeDuration - 0.000_001
        }
    }

    mutating func clear() {
        points = []
        activeSegmentByButton = [:]
        nextSegmentID = 0
    }
}
