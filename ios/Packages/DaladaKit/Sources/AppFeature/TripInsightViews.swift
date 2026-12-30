import DaladaCore
import DesignComponents
import DesignSupport
import DesignTokens
import SwiftUI

/// Список своих вещей ещё грузится: карточка с серыми строками на месте `CardList`.
struct CardListPlaceholder: View {
    var body: some View {
        ScrollView {
            CardListSkeleton(layout: .section, count: 6)
                .screenPadding()
                .padding(.vertical, AppSpacing.md)
        }
        .scrollDisabled(true)
        .transition(.opacity)
    }
}

/// «Сезон» над списком «Мои поездки»: дни выездов за полгода (`CalendarHeatmap`) и километры по
/// месяцам (`BarChart`). Без своих поездок за год карточки нет.
struct TripSeasonCard: View {
    let season: TripSeason?

    private static let weeks = 26
    private static let distanceFormat = ChartValueFormat.custom { TripFormat.distance($0) }

    var body: some View {
        if let season, !season.isEmpty {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                if hasRecentDays(season) {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        SectionHeader(String(localized: "trips.season.days"))
                        CalendarHeatmap(values: season.days, weeks: Self.weeks, valueFormat: Self.distanceFormat)
                    }
                }
                // Один месяц — одна полоса на весь экран: сравнивать не с чем.
                if season.months.count > 1 {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        SectionHeader(String(localized: "trips.season.months"))
                        BarChart(
                            dataPoints: season.months.map(Self.point),
                            series: .keyed("distance", name: String(localized: "trip.stat.distance"), coloring: .solid(AppColors.accent)),
                            valueFormat: Self.distanceFormat
                        )
                    }
                }
            }
            .cardContentPadding()
            .cardStyle()
        }
    }

    /// Поездка полгода назад и раньше в календарь не попадает: пустую сетку не показываем.
    private func hasRecentDays(_ season: TripSeason) -> Bool {
        guard let last = season.days.keys.max(),
              let first = Calendar.current.date(byAdding: .weekOfYear, value: -(Self.weeks - 1), to: Date())
        else { return false }
        return last >= first
    }

    private static func point(_ month: TripSeason.Month) -> ChartValuePoint {
        ChartValuePoint(
            label: month.start.formatted(.iso8601.year().month()),
            axisLabel: month.start.formatted(.dateTime.month(.abbreviated)),
            title: month.start.formatted(.dateTime.month(.wide).year()),
            date: month.start,
            isPartial: month.isCurrent,
            values: ["distance": month.distanceM]
        )
    }
}

/// Профиль высоты своей поездки (`ElevationProfile`): подержать палец — высота в этом месте пути.
struct TripElevationCard: View {
    let track: ElevationTrack

    var body: some View {
        // Подпись под пальцем встаёт над графиком — ей нужен просвет под заголовком.
        VStack(alignment: .leading, spacing: AppSpacing.xl) {
            SectionHeader(String(localized: "trip.elevation.title"))
            ElevationProfile(
                track.samples.map { ElevationProfile.Sample(distance: $0.distanceM, elevation: $0.altitudeM) },
                distanceText: { TripFormat.distance($0) },
                elevationText: { TripFormat.altitude($0) }
            )
        }
        .cardContentPadding()
        .cardStyle()
    }
}
