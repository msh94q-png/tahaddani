import XCTest
@testable import QuizCore

final class QuizCoreTests: XCTestCase {
    /// The same questions.json the app ships, at the repository root.
    static let bank: QuestionBank = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() }
        let data = try! Data(contentsOf: url.appendingPathComponent("questions.json"))
        return try! QuestionBank(data: data)
    }()

    func testEveryCategoryHasEnoughQuestions() {
        for c in Catalog.categories {
            XCTAssertGreaterThanOrEqual(Self.bank.count(c.id), 90, c.title)
        }
    }

    func testQuestionsAreWellFormed() {
        for list in Self.bank.byCategory {
            XCTAssertEqual(Set(list.map(\.q)).count, list.count, "duplicate question")
            for q in list {
                XCTAssertEqual(q.o.count, 4, q.q)
                XCTAssertEqual(Set(q.o).count, 4, q.q)
            }
        }
    }

    func testGeneratorMatchesWebVersion() {
        var r = Mulberry32(seed: 7)
        XCTAssertEqual(r.next(), 0.011704753153026104, accuracy: 1e-15)
        XCTAssertEqual(r.next(), 0.06195825757458806, accuracy: 1e-15)
        XCTAssertEqual(r.next(), 0.97690763277933, accuracy: 1e-14)
    }

    /// Reference decks computed with the web page's own code: a code made on the web must
    /// give the same questions, in the same option order, in the app.
    func testDecksMatchWebVersion() {
        let cases: [(Int, Int, [(String, Int, String)])] = [
            (2, 12345, [("المنتخب السعودي وصل دور الـ16 في كأس العالم عام…", 0, "1994"),
                        ("نادي الاتحاد من أي مدينة؟", 0, "جدة"),
                        ("كأس العالم للأندية 2025 أقيمت في…", 0, "أمريكا"),
                        ("«كلين شيت» يعني…", 0, "ما دخل مرمى الفريق ولا هدف"),
                        ("السعودية بتستضيف كأس العالم عام…", 3, "2026"),
                        ("حارس المرمى يقدر يمسك الكرة بيده داخل…", 3, "دائرة المنتصف"),
                        ("ملعب «الجوهرة المشعة» في أي مدينة؟", 2, "الرياض")]),
            (0, 0, [("ما عاصمة روسيا؟", 1, "سانت بطرسبرغ"),
                    ("ما أكبر دولة في العالم مساحة؟", 0, "روسيا"),
                    ("ما الرمز الكيميائي للذهب؟", 1, "Ag"),
                    ("ما عاصمة باكستان؟", 0, "إسلام آباد"),
                    ("ما أطول نهر في أفريقيا؟", 3, "النيجر"),
                    ("ما أقرب كوكب للشمس؟", 0, "عطارد"),
                    ("كم يوم تقريبًا تحتاج الأرض عشان تدور حول الشمس؟", 0, "365")]),
        ]
        for (cat, seed, expected) in cases {
            let deck = Deck.build(Self.bank, category: cat, seed: seed)
            XCTAssertEqual(deck.count, Deck.size)
            for (d, e) in zip(deck, expected) {
                XCTAssertEqual(d.text, e.0)
                XCTAssertEqual(d.answer, e.1, d.text)
                XCTAssertEqual(d.options[0], e.2, d.text)
            }
        }
    }

    func testDeckKeepsTheRightAnswer() {
        for cat in 0..<Catalog.categories.count {
            for seed in [1, 999, 46655] {
                for d in Deck.build(Self.bank, category: cat, seed: seed) {
                    let q = Self.bank.byCategory[cat].first { $0.q == d.text }!
                    XCTAssertEqual(d.options[d.answer], q.o[0])
                    XCTAssertEqual(Set(d.options), Set(q.o))
                }
            }
        }
    }

    func testPoints() {
        XCTAssertEqual(Deck.points(correct: false, timeLeft: 15), 0)
        XCTAssertEqual(Deck.points(correct: true, timeLeft: 15), 25)
        XCTAssertEqual(Deck.points(correct: true, timeLeft: 0.2), 11)
        XCTAssertEqual(Deck.points(correct: true, timeLeft: 0), 10)
        var run = PlayerRun(name: "سعود")
        run.record(correct: true, timeLeft: 9.4)
        run.record(correct: false, timeLeft: 3)
        XCTAssertEqual(run.score, 20)
        XCTAssertEqual(run.results, [true, false])
    }

    func testChallengeCodeRoundTrip() {
        let c = ChallengeCode(category: 6, seed: 46655, score: 175, name: "أبو-فهد")
        XCTAssertEqual(c.text, "GZZZ-4V-أبو فهد")
        XCTAssertEqual(ChallengeCode(c.text), ChallengeCode(category: 6, seed: 46655, score: 175, name: "أبو فهد"))
        XCTAssertEqual(ChallengeCode(category: 3, seed: 5, score: 0, name: "x").text, "D005-0-x")
    }

    func testChallengeCodeFromWeb() {
        // The code the web version made in testing.
        let c = ChallengeCode("DLTN-0-أبو فهد")
        XCTAssertEqual(c?.category, 3)
        XCTAssertEqual(c?.seed, Int("LTN", radix: 36))
        XCTAssertEqual(c?.name, "أبو فهد")
        XCTAssertEqual(ChallengeCode("  a001-a  ")?.name, "خويك")
    }

    func testBadCodesAreRefused() {
        for bad in ["", "hello", "Z001-1-x", "A01-1-x", "A001-ZZ-x", "A001", "A0!1-1-x"] {
            XCTAssertNil(ChallengeCode(bad), bad)
        }
    }

    func testUnlocking() {
        XCTAssertTrue(Catalog.isUnlocked(0, owned: []))
        XCTAssertFalse(Catalog.isUnlocked(2, owned: []))
        XCTAssertTrue(Catalog.isUnlocked(2, owned: [Catalog.productPrefix + "pack.kora"]))
        XCTAssertFalse(Catalog.isUnlocked(3, owned: [Catalog.productPrefix + "pack.kora"]))
        XCTAssertTrue(Catalog.isUnlocked(5, owned: [Catalog.allAccessID]))
        XCTAssertFalse(Catalog.isUnlocked(9, owned: [Catalog.allAccessID]))
        XCTAssertEqual(Set(Catalog.productIDs).count, 7)
    }

    func testOnlineMatch() {
        var m = OnlineMatchData(category: 1, seed: 42)
        XCTAssertNil(m.winner(of: ["a", "b"]))
        m.record(player: "a", name: "سعود", score: 90)
        XCTAssertTrue(m.hasPlayed("a"))
        XCTAssertFalse(m.hasPlayed("b"))
        XCTAssertNil(m.winner(of: ["a", "b"]))
        m.record(player: "b", name: "فهد", score: 120, results: [true, false])
        XCTAssertEqual(m.winner(of: ["a", "b"]), "b")
        XCTAssertEqual(m.run(of: "b", fallbackName: "?")?.results, [true, false])
        XCTAssertEqual(m.run(of: "b", fallbackName: "?")?.name, "فهد")
        XCTAssertNil(m.run(of: "c", fallbackName: "?"))
        let back = OnlineMatchData.decode(m.encoded())
        XCTAssertEqual(back, m)
        var draw = OnlineMatchData(category: 0, seed: 1)
        draw.record(player: "a", name: "a", score: 50)
        draw.record(player: "b", name: "b", score: 50)
        XCTAssertNil(draw.winner(of: ["a", "b"]))
        XCTAssertNil(OnlineMatchData.decode(Data()))
    }
}
