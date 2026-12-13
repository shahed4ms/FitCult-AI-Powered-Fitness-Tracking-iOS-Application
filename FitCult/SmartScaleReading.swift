import Foundation

enum SmartScaleMetric: String, CaseIterable, Identifiable, Sendable {
    case weight = "Weight"
    case bodyFat = "Body fat"
    case leanMass = "Lean body mass"
    case bmi = "BMI"

    var id: Self { self }

    func display(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        switch self {
        case .weight, .leanMass: return number + " kg"
        case .bodyFat: return number + "%"
        case .bmi: return number
        }
    }

    func normalizedValue(_ value: Double) -> Double? {
        guard value.isFinite, value >= 0 else { return nil }
        switch self {
        case .bodyFat: return value <= 1 ? value * 100 : nil
        case .weight, .leanMass, .bmi: return value > 0 ? value : nil
        }
    }
}

struct SmartScaleSource: Identifiable, Hashable, Sendable {
    let id: String
    let name: String

    var isHealthify: Bool {
        name.localizedCaseInsensitiveContains("healthify") || id.localizedCaseInsensitiveContains("healthify")
    }
}

struct SmartScaleReading: Identifiable, Sendable {
    let id: UUID
    let metric: SmartScaleMetric
    let value: Double
    let date: Date
    let source: SmartScaleSource
}

struct SmartScaleSnapshot: Sendable {
    let readings: [SmartScaleReading]
    let unavailable: Set<SmartScaleMetric>

    var sources: [SmartScaleSource] {
        var seen: Set<String> = []
        return readings.sorted { $0.date > $1.date }
            .map(\.source)
            .filter { seen.insert($0.id).inserted }
            .sorted {
                if $0.isHealthify != $1.isHealthify { return $0.isHealthify }
                let ordered = $0.name.localizedStandardCompare($1.name)
                return ordered == .orderedSame ? $0.id < $1.id : ordered == .orderedAscending
            }
    }

    func readings(for metric: SmartScaleMetric, sourceID: String) -> [SmartScaleReading] {
        readings.filter { $0.metric == metric && $0.source.id == sourceID }.sorted { $0.date < $1.date }
    }
}
