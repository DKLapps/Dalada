import Foundation
import Testing
@testable import DaladaCore

@Suite("ElevationTrack")
struct ElevationTrackTests {
    /// Точки через `step` метров к северу; высота — по номеру точки.
    private func points(_ count: Int, step: Double = 20, altitude: (Int) -> Double?) -> [ExportedTrackPoint] {
        let start = GeoPoint(latitude: 43.1, longitude: 77.0)
        return (0..<count).map { index in
            let place = start.destination(distanceM: Double(index) * step, bearingDegrees: 0)
            return ExportedTrackPoint(longitude: place.longitude, latitude: place.latitude, altitude: altitude(index))
        }
    }

    @Test func climbKeepsItsHeights() throws {
        let track = try #require(ElevationTrack(points: points(101) { 1500 + Double($0) }))
        let first = try #require(track.samples.first)
        let last = try #require(track.samples.last)
        #expect(abs(first.distanceM) < 0.1)
        #expect(abs(last.distanceM - 2000) < 5)
        #expect(abs(first.altitudeM - 1500) < 5)
        #expect(abs(last.altitudeM - 1600) < 5)
        #expect(track.samples[1...].allSatisfy { $0.altitudeM > 1500 })
    }

    @Test func noiseIsSmoothed() throws {
        // Подъём на 100 м с «пилой» ±10 м. Через 19 м, а не 20: край окна сглаживания (60 м) между точками.
        let track = try #require(ElevationTrack(points: points(101, step: 19) { 1500 + Double($0) + ($0.isMultiple(of: 2) ? 10 : -10) }))
        let steps = zip(track.samples, track.samples.dropFirst()).map { abs($1.altitudeM - $0.altitudeM) }
        #expect((steps.max() ?? 100) < 5)
    }

    @Test func zeroMeansUnknown() throws {
        // Каждая пятая высота не измерена: в профиле нет провала до нуля.
        let track = try #require(ElevationTrack(points: points(101) { $0.isMultiple(of: 5) ? 0 : 1500 + Double($0) }))
        #expect(track.samples.allSatisfy { $0.altitudeM > 1490 })
        #expect(ElevationTrack(points: points(101) { $0.isMultiple(of: 2) ? 0 : 1500 + Double($0) }) == nil, "высоты мало")
        #expect(ElevationTrack(points: points(101) { _ in nil }) == nil)
    }

    @Test func nothingToShow() {
        #expect(ElevationTrack(points: []) == nil)
        #expect(ElevationTrack(points: points(10) { 1500 + Double($0) * 10 }) == nil, "короткий путь")
        #expect(ElevationTrack(points: points(101) { _ in 1500 }) == nil, "ровный путь")
    }

    @Test func longTrackIsThinned() throws {
        let track = try #require(ElevationTrack(points: points(5000) { 1500 + Double($0) / 10 }))
        #expect(track.samples.count <= ElevationTrack.maxSamples + 1)
        #expect(abs((track.samples.last?.distanceM ?? 0) - 99_980) < 100)
    }
}
