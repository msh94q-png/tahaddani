import Foundation

/// One question as stored in questions.json. The first option is always the right answer.
public struct Question: Codable, Equatable, Sendable {
    public let c: Int
    public let q: String
    public let o: [String]
    public init(c: Int, q: String, o: [String]) { self.c = c; self.q = q; self.o = o }
}

public struct QuizCategory: Identifiable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let subtitle: String
    public let color: UInt32
    /// nil means free.
    public let productID: String?
    public var isFree: Bool { productID == nil }
}

public enum Catalog {
    public static let productPrefix = "com.tahaddaniquiz.app."
    public static let allAccessID = productPrefix + "pack.all"

    /// Order matters: the index is the category id in questions.json and in challenge codes.
    public static let categories: [QuizCategory] = [
        .init(id: 0, title: "معلومات عامة", subtitle: "عواصم وعلوم وأرقام", color: 0xFFD27A, productID: nil),
        .init(id: 1, title: "السعودية والخليج", subtitle: "مدن وتاريخ وعادات", color: 0x7EE0B5, productID: productPrefix + "pack.gulf"),
        .init(id: 2, title: "كورة", subtitle: "الدوري وكأس العالم", color: 0xFF9F7A, productID: productPrefix + "pack.kora"),
        .init(id: 3, title: "دين", subtitle: "قرآن وسيرة", color: 0xC9B6FF, productID: productPrefix + "pack.deen"),
        .init(id: 4, title: "جيل الثمانينات", subtitle: "رسوم ومسلسلات الطيبين", color: 0xFFB3C7, productID: productPrefix + "pack.gen80"),
        .init(id: 5, title: "جيل التسعينات", subtitle: "بلايستيشن وكابتن ماجد", color: 0x9FD8FF, productID: productPrefix + "pack.gen90"),
        .init(id: 6, title: "جيل الألفين", subtitle: "نوكيا والماسنجر وسبيستون", color: 0xF2E27A, productID: productPrefix + "pack.gen2000"),
    ]

    /// Every product the app sells, all non-consumable.
    public static var productIDs: [String] { [allAccessID] + categories.compactMap(\.productID) }

    public static func isUnlocked(_ category: Int, owned: Set<String>) -> Bool {
        guard categories.indices.contains(category) else { return false }
        let c = categories[category]
        guard let id = c.productID else { return true }
        return owned.contains(id) || owned.contains(allAccessID)
    }
}

public struct QuestionBank: Sendable {
    /// Questions of each category, in file order (the order decks are drawn from).
    public let byCategory: [[Question]]

    public init(questions: [Question]) {
        var lists = Array(repeating: [Question](), count: Catalog.categories.count)
        for q in questions where lists.indices.contains(q.c) && q.o.count == 4 { lists[q.c].append(q) }
        byCategory = lists
    }

    public init(data: Data) throws {
        self.init(questions: try JSONDecoder().decode([Question].self, from: data))
    }

    public func count(_ category: Int) -> Int { byCategory.indices.contains(category) ? byCategory[category].count : 0 }
}
