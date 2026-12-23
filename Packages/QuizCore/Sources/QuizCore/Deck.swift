import Foundation

/// The same generator the web version uses (mulberry32), so a seed gives the same questions in both.
public struct Mulberry32 {
    private var a: UInt32
    public init(seed: UInt32) { a = seed }
    public mutating func next() -> Double {
        a = a &+ 0x6D2B_79F5
        var t = (a ^ (a >> 15)) &* (1 | a)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4_294_967_296.0
    }
}

public struct DeckQuestion: Codable, Equatable, Sendable {
    public let text: String
    public let options: [String]
    public let answer: Int
}

public enum Deck {
    public static let size = 7
    public static let seconds = 15.0
    public static let maxSeed = 46_656 // 36^3: three base-36 characters in a challenge code
    public static var maxScore: Int { size * 25 }

    static func shuffle<T>(_ x: inout [T], _ r: inout Mulberry32) {
        guard x.count > 1 else { return }
        for i in stride(from: x.count - 1, through: 1, by: -1) {
            let j = Int((r.next() * Double(i + 1)).rounded(.down))
            x.swapAt(i, j)
        }
    }

    public static func build(_ bank: QuestionBank, category: Int, seed: Int) -> [DeckQuestion] {
        guard bank.byCategory.indices.contains(category) else { return [] }
        let all = bank.byCategory[category]
        var r = Mulberry32(seed: UInt32(truncatingIfNeeded: seed + 7))
        var idx = Array(all.indices)
        shuffle(&idx, &r)
        return idx.prefix(size).map { i in
            let q = all[i]
            var order = [0, 1, 2, 3]
            shuffle(&order, &r)
            return DeckQuestion(text: q.q, options: order.map { q.o[$0] }, answer: order.firstIndex(of: 0)!)
        }
    }

    public static func randomSeed() -> Int { Int.random(in: 0..<maxSeed) }

    /// 10 for a right answer plus one point for every second left (rounded up).
    public static func points(correct: Bool, timeLeft: Double) -> Int {
        correct ? 10 + Int(max(0, min(seconds, timeLeft)).rounded(.up)) : 0
    }
}

public struct PlayerRun: Codable, Equatable, Sendable {
    public var name: String
    public var score = 0
    public var results: [Bool] = []
    public init(name: String) { self.name = name }
    public mutating func record(correct: Bool, timeLeft: Double) {
        score += Deck.points(correct: correct, timeLeft: timeLeft)
        results.append(correct)
    }
}
