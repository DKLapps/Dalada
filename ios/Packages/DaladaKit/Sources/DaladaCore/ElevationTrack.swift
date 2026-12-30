import Foundation

/// Профиль высоты трека: высота вдоль пути, сглаженная и прореженная для графика.
///
/// GPS ошибается по высоте на 5–15 м, поэтому сырые точки дают «пилу»: каждая точка усредняется с
/// соседними по пути. Ноль — это «высоту не измерили» (`TrackEncoding` пишет 0 вместо пустой), а не
/// уровень моря: такие точки пропускаются.
public struct ElevationTrack: Equatable, Sendable {
    public struct Sample: Equatable, Sendable {
        /// Метры от старта.
        public let distanceM: Double
        /// Высота над уровнем моря, метры.
        public let altitudeM: Double

        public init(distanceM: Double, altitudeM: Double) {
            self.distanceM = distanceM
            self.altitudeM = altitudeM
        }
    }

    /// Короче — графика нет: на таком пути виден только шум GPS.
    static let minDistanceM = 500.0
    /// Перепад меньше — путь ровный, рисовать нечего.
    static let minRangeM = 20.0
    /// Высота известна хотя бы у такой доли точек.
    static let minKnownShare = 0.7
    /// Полуширина окна сглаживания вдоль пути.
    static let smoothingRadiusM = 60.0
    /// Больше точек на экране телефона не различить.
    static let maxSamples = 200

    public let samples: [Sample]

    /// `nil`, если показывать нечего: путь короткий или ровный, высоты почти нет.
    public init?(points: [ExportedTrackPoint]) {
        guard points.count >= 2 else { return nil }
        var known: [Sample] = []
        var distance = 0.0
        var previous: GeoPoint?
        for point in points {
            let place = GeoPoint(latitude: point.latitude, longitude: point.longitude)
            if let previous { distance += previous.distance(to: place) }
            previous = place
            if let altitude = point.altitude, altitude != 0 {
                known.append(Sample(distanceM: distance, altitudeM: altitude))
            }
        }
        guard distance >= Self.minDistanceM,
              Double(known.count) >= Double(points.count) * Self.minKnownShare
        else { return nil }

        let thinned = Self.thinned(Self.smoothed(known), length: distance)
        let heights = thinned.map(\.altitudeM)
        guard thinned.count >= 2, let low = heights.min(), let high = heights.max(), high - low >= Self.minRangeM
        else { return nil }
        samples = thinned
    }

    /// Среднее по окну вдоль пути; окно едет вместе с точкой, поэтому проход один.
    private static func smoothed(_ samples: [Sample]) -> [Sample] {
        var result: [Sample] = []
        result.reserveCapacity(samples.count)
        var start = 0
        var end = 0
        var sum = 0.0
        for sample in samples {
            while end < samples.count, samples[end].distanceM <= sample.distanceM + smoothingRadiusM {
                sum += samples[end].altitudeM
                end += 1
            }
            while samples[start].distanceM < sample.distanceM - smoothingRadiusM {
                sum -= samples[start].altitudeM
                start += 1
            }
            result.append(Sample(distanceM: sample.distanceM, altitudeM: sum / Double(end - start)))
        }
        return result
    }

    /// Не больше `maxSamples` точек, через равные отрезки пути; первая и последняя остаются.
    private static func thinned(_ samples: [Sample], length: Double) -> [Sample] {
        guard samples.count > maxSamples, let last = samples.last else { return samples }
        let step = length / Double(maxSamples - 1)
        var result: [Sample] = []
        var next = 0.0
        for sample in samples where sample.distanceM >= next {
            result.append(sample)
            next = sample.distanceM + step
        }
        if result.last != last { result.append(last) }
        return result
    }
}
