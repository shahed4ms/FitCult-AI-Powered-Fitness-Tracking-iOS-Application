import Foundation

struct MonthlyActivity {
    struct Day: Identifiable {
        let date: Date
        let number: Int
        let count: Int

        var id: Date { date }
        var intensity: Int { min(count, 4) }
    }

    let leadingSpaces: Int
    let days: [Day]
    let weekdays: [String]
    var activeDays: Int { days.filter { $0.count > 0 }.count }

    init(month: Date, workouts: [Workout], calendar: Calendar = .current) {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        weekdays = Array(symbols.dropFirst(first)) + Array(symbols.prefix(first))
        guard let interval = calendar.dateInterval(of: .month, for: month),
              let range = calendar.range(of: .day, in: .month, for: month)
        else {
            leadingSpaces = 0
            days = []
            return
        }

        let weekday = calendar.component(.weekday, from: interval.start)
        leadingSpaces = (weekday - calendar.firstWeekday + 7) % 7
        var totals: [Date: Int] = [:]
        for workout in workouts where workout.date >= interval.start && workout.date < interval.end {
            totals[calendar.startOfDay(for: workout.date), default: 0] += 1
        }
        days = range.enumerated().compactMap { offset, number in
            guard let day = calendar.date(byAdding: .day, value: offset, to: interval.start) else { return nil }
            return Day(date: day, number: number, count: totals[calendar.startOfDay(for: day), default: 0])
        }
    }
}
