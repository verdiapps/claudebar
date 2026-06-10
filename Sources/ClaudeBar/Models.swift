import Foundation

// MARK: - API response (https://api.anthropic.com/api/oauth/usage)

struct UsageBucket: Decodable, Sendable {
    let utilization: Double
    let resetsAt: Date?
}

struct ExtraUsage: Decodable, Sendable {
    let isEnabled: Bool
    let monthlyLimit: Double?
    let usedCredits: Double?
    let utilization: Double?
    let currency: String?
}

struct UsageResponse: Decodable, Sendable {
    let fiveHour: UsageBucket?
    let sevenDay: UsageBucket?
    let sevenDayOpus: UsageBucket?
    let sevenDaySonnet: UsageBucket?
    let extraUsage: ExtraUsage?
}

// MARK: - Snapshot used by the UI

struct UsageSnapshot: Sendable {
    let fiveHour: Double
    let fiveHourResetsAt: Date?
    let sevenDay: Double?
    let sevenDayResetsAt: Date?
    let sevenDayOpus: Double?
    let sevenDaySonnet: Double?
    let extraUsage: ExtraUsage?
    let fetchedAt: Date

    init(response: UsageResponse, fetchedAt: Date = .now) {
        self.fiveHour = response.fiveHour?.utilization ?? 0
        self.fiveHourResetsAt = response.fiveHour?.resetsAt
        self.sevenDay = response.sevenDay?.utilization
        self.sevenDayResetsAt = response.sevenDay?.resetsAt
        self.sevenDayOpus = response.sevenDayOpus?.utilization
        self.sevenDaySonnet = response.sevenDaySonnet?.utilization
        self.extraUsage = response.extraUsage
        self.fetchedAt = fetchedAt
    }

    var percent: Int { Int(min(max(fiveHour, 0), 100).rounded()) }
    var remainingPercent: Int { 100 - percent }
}

// MARK: - Usage level → color thresholds

enum UsageLevel: Sendable {
    case normal      // < 50%
    case elevated    // 50–80%
    case high        // 80–95%
    case critical    // > 95%

    init(percent: Double) {
        switch percent {
        case ..<50: self = .normal
        case ..<80: self = .elevated
        case ..<95: self = .high
        default: self = .critical
        }
    }
}

// MARK: - Date parsing (API returns microsecond fractions, e.g. "2026-06-11T00:10:00.386878+00:00")

enum APIDecoding {
    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            guard let date = parseISO8601(string) else {
                throw DecodingError.dataCorrupted(.init(
                    codingPath: decoder.codingPath,
                    debugDescription: "Unparseable date: \(string)"
                ))
            }
            return date
        }
        return decoder
    }

    static func parseISO8601(_ string: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: string) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        if let range = string.range(of: #"\.\d+"#, options: .regularExpression) {
            return formatter.date(from: string.replacingCharacters(in: range, with: ""))
        }
        return formatter.date(from: string)
    }
}
