import Foundation

/// What a Game Center turn-based match carries between the two players.
public struct OnlineMatchData: Codable, Equatable, Sendable {
    public var category: Int
    public var seed: Int
    /// Game Center player id -> score, filled in as each player finishes.
    public var scores: [String: Int] = [:]
    public var names: [String: String] = [:]
    /// Right or wrong for each question, per player.
    public var results: [String: [Bool]] = [:]

    public init(category: Int, seed: Int) { self.category = category; self.seed = seed }

    /// A player's finished run, as it was recorded.
    public func run(of player: String, fallbackName: String) -> PlayerRun? {
        guard let s = scores[player] else { return nil }
        var r = PlayerRun(name: names[player] ?? fallbackName)
        r.score = s
        r.results = results[player] ?? []
        return r
    }

    public func encoded() -> Data { (try? JSONEncoder().encode(self)) ?? Data() }

    public static func decode(_ data: Data?) -> OnlineMatchData? {
        guard let data, !data.isEmpty else { return nil }
        return try? JSONDecoder().decode(OnlineMatchData.self, from: data)
    }

    public func hasPlayed(_ player: String) -> Bool { scores[player] != nil }

    public mutating func record(player: String, name: String, score: Int, results r: [Bool] = []) {
        scores[player] = score
        names[player] = name
        results[player] = r
    }

    /// Winner's player id, or nil for a draw or an unfinished match.
    public func winner(of players: [String]) -> String? {
        let s = players.compactMap { p in scores[p].map { (p, $0) } }
        guard s.count == players.count, s.count >= 2 else { return nil }
        let best = s.map(\.1).max()!
        let top = s.filter { $0.1 == best }
        return top.count == 1 ? top[0].0 : nil
    }
}
