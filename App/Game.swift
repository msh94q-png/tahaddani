import SwiftUI
import QuizCore
import UIKit

/// The whole game flow: which screen is up, the deck, the players and the timer.
@MainActor
final class Game: ObservableObject {
    enum Mode: Equatable {
        case local          // two players take turns on this phone
        case sendCode       // play, then send a code to a friend
        case replyCode      // replay a friend's code
        case online         // Game Center turn-based match
    }

    enum Screen: Equatable {
        case home, categories, names, enterCode, play, handoff, result, shop, waiting
    }

    @Published var screen: Screen = .home
    @Published var mode: Mode = .local
    @Published var category = 0
    @Published private(set) var seed = 0
    @Published private(set) var deck: [DeckQuestion] = []
    @Published private(set) var players: [PlayerRun] = []
    @Published private(set) var current = 0
    @Published private(set) var index = 0
    @Published private(set) var timeLeft = Deck.seconds
    @Published private(set) var picked: Int?
    @Published private(set) var revealed = false
    /// The friend's result when replaying a code, or the opponent's in an online match.
    @Published var opponent: PlayerRun?
    @Published var onlineNote: String?

    @AppStorage("name1") var name1 = ""
    @AppStorage("name2") var name2 = ""

    let bank: QuestionBank
    private var timer: Timer?
    /// Called when an online player finishes their questions.
    var onOnlineFinished: ((PlayerRun) -> Void)?

    init() {
        let url = Bundle.main.url(forResource: "questions", withExtension: "json")
        let data = url.flatMap { try? Data(contentsOf: $0) } ?? Data("[]".utf8)
        bank = (try? QuestionBank(data: data)) ?? QuestionBank(questions: [])
    }

    var currentQuestion: DeckQuestion? { deck.indices.contains(index) ? deck[index] : nil }
    var currentPlayer: PlayerRun? { players.indices.contains(current) ? players[current] : nil }
    var categoryInfo: QuizCategory { Catalog.categories[category] }

    var challengeCode: ChallengeCode? {
        guard mode == .sendCode, let p = players.first else { return nil }
        return ChallengeCode(category: category, seed: seed, score: p.score, name: p.name)
    }

    // MARK: navigation

    func go(_ s: Screen) {
        stopTimer()
        withAnimation(.easeOut(duration: 0.2)) { screen = s }
    }

    func choose(mode m: Mode) {
        mode = m
        opponent = nil
        go(.categories)
    }

    // MARK: starting

    func startLocal(_ a: String, _ b: String) {
        name1 = a; name2 = b
        begin(names: [a, b], seed: Deck.randomSeed())
    }

    func startSend(_ name: String) {
        name1 = name
        begin(names: [name], seed: Deck.randomSeed())
    }

    func startReply(_ code: ChallengeCode, name: String) {
        name1 = name
        mode = .replyCode
        category = code.category
        var friend = PlayerRun(name: code.name)
        friend.score = code.score
        opponent = friend
        begin(names: [name], seed: code.seed)
    }

    func startOnline(category c: Int, seed s: Int, me: String) {
        mode = .online
        category = c
        opponent = nil
        onlineNote = nil
        begin(names: [me], seed: s)
    }

    /// An online match whose result is in: show both players' answers.
    func showOnlineResult(category c: Int, seed s: Int, me: PlayerRun, opponent other: PlayerRun) {
        mode = .online
        category = c
        seed = s
        deck = Deck.build(bank, category: c, seed: s)
        players = [me]
        opponent = other
        current = 0
        Feedback.finish()
        go(.result)
    }

    /// Online: nothing to play right now, just a message.
    func showOnlineNote(_ note: String, keepScore: Bool = false) {
        mode = .online
        if !keepScore { players = [] }
        onlineNote = note
        go(.waiting)
    }

    private func begin(names: [String], seed s: Int) {
        seed = s
        deck = Deck.build(bank, category: category, seed: s)
        players = names.map(PlayerRun.init(name:))
        current = 0
        index = 0
        go(.play)
        startQuestion()
    }

    // MARK: playing

    func startQuestion() {
        picked = nil
        revealed = false
        timeLeft = Deck.seconds
        stopTimer()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard screen == .play, !revealed else { return }
        timeLeft = max(0, timeLeft - 0.1)
        if timeLeft <= 0 { answer(nil) }
    }

    func answer(_ choice: Int?) {
        guard !revealed, let q = currentQuestion, players.indices.contains(current) else { return }
        stopTimer()
        revealed = true
        picked = choice
        let correct = choice == q.answer
        players[current].record(correct: correct, timeLeft: timeLeft)
        Feedback.answer(correct: correct)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { [weak self] in self?.next() }
    }

    private func next() {
        guard screen == .play else { return }
        index += 1
        if index < deck.count {
            startQuestion()
        } else if mode == .local && current == 0 && players.count > 1 {
            current = 1
            index = 0
            go(.handoff)
        } else if mode == .online, let me = players.first {
            go(.waiting)
            onOnlineFinished?(me)
        } else {
            Feedback.finish()
            go(.result)
        }
    }

    func secondPlayerReady() {
        go(.play)
        startQuestion()
    }

    func playAgain() { go(.categories) }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

enum Feedback {
    static func answer(correct: Bool) {
        UINotificationFeedbackGenerator().notificationOccurred(correct ? .success : .error)
    }
    static func finish() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
