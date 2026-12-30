import Foundation
import Testing
@testable import DaladaCore

@Suite("TripSeason")
struct TripSeasonTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Almaty") ?? .gmt
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
    }

    private func trip(_ start: Date, _ end: Date, distanceM: Int) -> TripSummary {
        TripSummary(id: UUID(), activity: .fishing, title: "Поездка", note: nil, startedAt: start, endedAt: end,
                    movingSeconds: 3600, distanceM: distanceM, elevationGainM: 0, maxSpeedMps: nil, visibility: .private)
    }

    @Test func daysAndMonthsAddUp() {
        let season = TripSeason(
            trips: [
                trip(date(2026, 12, 5, 8), date(2026, 12, 5, 18), distanceM: 4000),
                trip(date(2026, 12, 5, 20), date(2026, 12, 5, 22), distanceM: 1000),
                trip(date(2026, 10, 10, 8), date(2026, 10, 11, 18), distanceM: 6000),
            ],
            now: date(2026, 12, 20), calendar: calendar
        )
        #expect(season.days[calendar.startOfDay(for: date(2026, 12, 5))] == 5000)
        #expect(season.days[calendar.startOfDay(for: date(2026, 10, 10))] == 3000, "два дня — поровну")
        #expect(season.days[calendar.startOfDay(for: date(2026, 10, 11))] == 3000)
        #expect(season.months.map(\.distanceM) == [6000, 0, 5000], "от первого месяца с поездкой, пустой — ноль")
        #expect(season.months.map(\.isCurrent) == [false, false, true])
    }

    @Test func oldTripsAreLeftOut() {
        let season = TripSeason(
            trips: [
                trip(date(2025, 12, 31, 8), date(2025, 12, 31, 18), distanceM: 9000),
                trip(date(2026, 1, 1, 8), date(2026, 1, 1, 18), distanceM: 2000),
            ],
            now: date(2026, 12, 20), calendar: calendar
        )
        #expect(season.days.count == 1)
        #expect(season.months.count == 12)
    }

    @Test func emptyWithoutTrips() {
        let season = TripSeason(trips: [], now: date(2026, 12, 20), calendar: calendar)
        #expect(season.isEmpty)
        #expect(season.months.isEmpty)
    }
}
