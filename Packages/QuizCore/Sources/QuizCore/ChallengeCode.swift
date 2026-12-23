import Foundation

/// A challenge a friend can replay: "<category letter><seed, 3 base-36 chars>-<score base 36>-<name>".
/// Same format as the web version, so codes work in both.
public struct ChallengeCode: Equatable, Sendable {
    public static let letters = Array("ABCDEFG")
    public let category: Int
    public let seed: Int
    public let score: Int
    public let name: String

    public init(category: Int, seed: Int, score: Int, name: String) {
        self.category = category; self.seed = seed; self.score = score; self.name = name
    }

    public var text: String {
        let s = String(seed, radix: 36).uppercased()
        let padded = String(repeating: "0", count: max(0, 3 - s.count)) + s
        let cleanName = String(name.replacingOccurrences(of: "-", with: " ").prefix(16))
        return "\(Self.letters[category])\(padded)-\(String(score, radix: 36).uppercased())-\(cleanName)"
    }

    public init?(_ raw: String) {
        let parts = raw.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "-")
        guard parts.count >= 2 else { return nil }
        let head = Array(parts[0].trimmingCharacters(in: .whitespaces).uppercased())
        guard head.count == 4, let c = Self.letters.firstIndex(of: head[0]),
              let seed = Int(String(head[1...]), radix: 36),
              let score = Int(parts[1].trimmingCharacters(in: .whitespaces), radix: 36),
              (0...Deck.maxScore).contains(score) else { return nil }
        let n = parts.dropFirst(2).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        self.init(category: c, seed: seed, score: score, name: String((n.isEmpty ? "خويك" : n).prefix(16)))
    }
}
