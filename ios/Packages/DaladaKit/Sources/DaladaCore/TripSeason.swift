import Foundation

/// Сезон по своим поездкам: километры по дням (календарь) и по месяцам (столбики).
public struct TripSeason: Equatable, Sendable {
    public struct Month: Equatable, Sendable, Identifiable {
        /// Первый день месяца.
        public let start: Date
        public let distanceM: Double
        /// Месяц ещё идёт.
        public let isCurrent: Bool

        public var id: Date { start }
    }

    /// Метры за день (ключ — начало дня). Поездка на несколько дней делится на них поровну.
    public let days: [Date: Double]
    /// Месяцы подряд, от первого с поездкой до текущего; пустые — с нулём.
    public let months: [Month]

    /// - Parameters:
    ///   - trips: свои поездки, в любом порядке.
    ///   - monthsBack: сколько последних месяцев считать, с текущим.
    public init(trips: [TripSummary], now: Date, calendar: Calendar, monthsBack: Int = 12) {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start,
              let first = calendar.date(byAdding: .month, value: -(max(1, monthsBack) - 1), to: thisMonth)
        else {
            days = [:]
            months = []
            return
        }
        var perDay: [Date: Double] = [:]
        for trip in trips where trip.distanceM > 0 {
            let covered = Self.days(of: trip, calendar: calendar)
            for day in covered where day >= first && day <= now {
                perDay[day, default: 0] += Double(trip.distanceM) / Double(covered.count)
            }
        }
        days = perDay

        guard let earliest = perDay.keys.min() else {
            months = []
            return
        }
        let totals = Dictionary(grouping: perDay) { calendar.dateInterval(of: .month, for: $0.key)?.start ?? $0.key }
            .mapValues { $0.reduce(0) { $0 + $1.value } }
        months = (0..<max(1, monthsBack)).compactMap { offset in
            guard let start = calendar.date(byAdding: .month, value: offset, to: first),
                  let end = calendar.date(byAdding: .month, value: 1, to: start),
                  end > earliest
            else { return nil }
            return Month(start: start, distanceM: totals[start] ?? 0, isCurrent: start == thisMonth)
        }
    }

    public var isEmpty: Bool { days.isEmpty }

    /// Дни, которых коснулась поездка. Запись, забытую на недели, не размазываем: не больше 31 дня.
    private static func days(of trip: TripSummary, calendar: Calendar) -> [Date] {
        let first = calendar.startOfDay(for: trip.startedAt)
        let last = max(first, calendar.startOfDay(for: trip.endedAt))
        var result = [first]
        while let day = result.last, day < last, result.count < 31,
              let next = calendar.date(byAdding: .day, value: 1, to: day) {
            result.append(next)
        }
        return result
    }
}
