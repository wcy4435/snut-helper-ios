import Foundation

struct WeatherInfo: Codable {
    var location: String
    var temperatureC: Int
    var conditionText: String
    var emoji: String
    var highC: Int
    var lowC: Int
}

final class WeatherService {
    static let shared = WeatherService()
    private init() {}

    func fetchHantaiWeather() async -> WeatherInfo? {
        if let w = await fetchOpenMeteo() { return w }
        return await fetchChinaWeather()
    }

    private func fetchOpenMeteo() async -> WeatherInfo? {
        guard let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=33.07&longitude=107.03&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min&timezone=Asia%2FShanghai&forecast_days=1") else { return nil }
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let current = root["current"] as? [String: Any],
                  let daily = root["daily"] as? [String: Any] else { return nil }
            let temp = Int((current["temperature_2m"] as? Double ?? 0).rounded())
            let code = current["weather_code"] as? Int ?? 0
            let highs = daily["temperature_2m_max"] as? [Double] ?? []
            let lows = daily["temperature_2m_min"] as? [Double] ?? []
            let (text, emoji) = mapWmo(code)
            return WeatherInfo(
                location: "汉台",
                temperatureC: temp,
                conditionText: text,
                emoji: emoji,
                highC: Int((highs.first ?? Double(temp)).rounded()),
                lowC: Int((lows.first ?? Double(temp)).rounded())
            )
        } catch {
            return nil
        }
    }

    private func fetchChinaWeather() async -> WeatherInfo? {
        guard let url = URL(string: "http://t.weather.itboy.net/api/weather/city/101110801") else { return nil }
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  (root["status"] as? Int) == 200,
                  let d = root["data"] as? [String: Any] else { return nil }
            let temp = Int(Double(d["wendu"] as? String ?? "0")?.rounded() ?? 0)
            let forecast = (d["forecast"] as? [[String: Any]])?.first
            let type = forecast?["type"] as? String ?? "多云"
            return WeatherInfo(
                location: "汉台",
                temperatureC: temp,
                conditionText: type,
                emoji: mapCnEmoji(type),
                highC: temp + 3,
                lowC: temp - 3
            )
        } catch {
            return nil
        }
    }

    private func mapWmo(_ code: Int) -> (String, String) {
        switch code {
        case 0: return ("晴", "☀️")
        case 1: return ("晴间多云", "🌤️")
        case 2: return ("多云", "⛅")
        case 3: return ("阴", "☁️")
        case 45, 48: return ("雾", "🌫️")
        case 51, 53, 55, 80, 81, 82: return ("阵雨", "🌦️")
        case 61, 63, 65: return ("雨", "🌧️")
        case 71, 73, 75, 77: return ("雪", "❄️")
        case 95, 96, 99: return ("雷阵雨", "⛈️")
        default: return ("多云", "⛅")
        }
    }

    private func mapCnEmoji(_ t: String) -> String {
        if t.contains("雷") { return "⛈️" }
        if t.contains("雪") { return "❄️" }
        if t.contains("雨") { return "🌧️" }
        if t.contains("阴") { return "☁️" }
        if t.contains("多云") { return "⛅" }
        if t.contains("晴") { return "☀️" }
        return "🌤️"
    }
}
