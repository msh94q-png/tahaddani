import GameKit
import QuizCore
import UIKit

/// Online play through Game Center turn-based matches: you play your 7 questions, Game Center
/// passes the turn to your friend, who plays the same questions; the higher score wins.
@MainActor
final class GameCenter: NSObject, ObservableObject {
    @Published private(set) var isAuthenticated = false
    weak var game: Game?

    private var match: GKTurnBasedMatch?
    private var data: OnlineMatchData?
    /// Category picked before opening the matchmaker, used when this player starts the match.
    private var pendingCategory = 0
    private var registered = false

    private var myID: String { GKLocalPlayer.local.gamePlayerID }

    func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in
                guard let self else { return }
                if let controller {
                    Self.present(controller)
                    return
                }
                self.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                if self.isAuthenticated && !self.registered {
                    GKLocalPlayer.local.register(self)
                    self.registered = true
                }
            }
        }
    }

    // MARK: matchmaking

    func startMatchmaking(category: Int) {
        guard isAuthenticated else { authenticate(); return }
        pendingCategory = category
        openMatchmaker(existing: false)
    }

    func showMatches() {
        guard isAuthenticated else { authenticate(); return }
        pendingCategory = 0
        openMatchmaker(existing: true)
    }

    private func openMatchmaker(existing: Bool) {
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = 2
        request.inviteMessage = "تحدّيتك في «تحدّاني»! خلنا نشوف مين أذكى."
        let vc = GKTurnBasedMatchmakerViewController(matchRequest: request)
        vc.turnBasedMatchmakerDelegate = self
        vc.showExistingMatches = existing
        Self.present(vc)
    }

    // MARK: turns

    private func handle(_ m: GKTurnBasedMatch, activated: Bool) {
        guard let game else { return }
        let d = OnlineMatchData.decode(m.matchData)
        if m.status == .ended {
            if activated || match?.matchID == m.matchID { showResult(m, d) }
            return
        }
        let myTurn = m.currentParticipant?.player?.gamePlayerID == myID
        guard myTurn else {
            if activated { game.showOnlineNote("ننتظر خصمك يلعب دوره. لما يخلص توصلك النتيجة.") }
            return
        }
        if let d, d.hasPlayed(myID) { return }
        // A turn that arrives in the background only starts play if the player is not busy.
        let idle: Set<Game.Screen> = [.home, .categories, .waiting, .result]
        guard activated || idle.contains(game.screen) else { return }

        match = m
        let start = d ?? OnlineMatchData(category: pendingCategory, seed: Deck.randomSeed())
        data = start
        game.onOnlineFinished = { [weak self] run in self?.finishTurn(run) }
        game.startOnline(category: start.category, seed: start.seed, me: GKLocalPlayer.local.displayName)
    }

    private func finishTurn(_ run: PlayerRun) {
        guard let m = match, var d = data, let game else { return }
        d.record(player: myID, name: run.name, score: run.score, results: run.results)
        data = d
        let others = m.participants.filter { $0.player?.gamePlayerID != myID }
        let everyonePlayed = others.allSatisfy { p in p.player.map { d.hasPlayed($0.gamePlayerID) } ?? false }

        if everyonePlayed {
            let ids = m.participants.compactMap { $0.player?.gamePlayerID }
            let winner = d.winner(of: ids)
            for p in m.participants {
                guard let id = p.player?.gamePlayerID else { continue }
                p.matchOutcome = winner == nil ? .tied : (winner == id ? .won : .lost)
            }
            m.endMatchInTurn(withMatch: d.encoded()) { [weak self] error in
                Task { @MainActor in
                    guard let self else { return }
                    if error != nil {
                        game.showOnlineNote("ما قدرنا نرسل النتيجة. تأكد من الإنترنت وافتح «مبارياتي الأونلاين».", keepScore: true)
                    } else {
                        self.showResult(m, d)
                    }
                }
            }
        } else {
            m.endTurn(withNextParticipants: others, turnTimeout: GKTurnTimeoutDefault, match: d.encoded()) { error in
                Task { @MainActor in
                    game.onlineNote = error == nil
                        ? "أرسلنا دورك! بيوصل خويك إشعار، ولما يلعب تطلع لك النتيجة في «مبارياتي الأونلاين»."
                        : "ما قدرنا نرسل دورك. تأكد من الإنترنت وجرب مرة ثانية."
                }
            }
        }
    }

    private func showResult(_ m: GKTurnBasedMatch, _ d: OnlineMatchData?) {
        guard let game, let d else { return }
        let otherID = m.participants.compactMap { $0.player?.gamePlayerID }.first { $0 != myID }
        let otherName = m.participants.first { $0.player?.gamePlayerID == otherID }?.player?.displayName ?? "خصمك"
        guard let me = d.run(of: myID, fallbackName: GKLocalPlayer.local.displayName),
              let otherID, let other = d.run(of: otherID, fallbackName: otherName) else {
            game.showOnlineNote("انتهت المباراة قبل ما يلعب الكل.")
            return
        }
        match = m
        data = d
        game.showOnlineResult(category: d.category, seed: d.seed, me: me, opponent: other)
    }

    // MARK: presenting Game Center screens

    static func topController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.flatMap(\.windows).first { $0.isKeyWindow }?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }

    static func present(_ vc: UIViewController) {
        topController()?.present(vc, animated: true)
    }

    static func dismissMatchmaker() {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let root = scenes.flatMap(\.windows).first(where: { $0.isKeyWindow })?.rootViewController else { return }
        var vc = root.presentedViewController
        while let current = vc {
            if current is GKTurnBasedMatchmakerViewController { current.dismiss(animated: true); return }
            vc = current.presentedViewController
        }
    }
}

extension GameCenter: GKTurnBasedMatchmakerViewControllerDelegate {
    nonisolated func turnBasedMatchmakerViewControllerWasCancelled(_ viewController: GKTurnBasedMatchmakerViewController) {
        Task { @MainActor in viewController.dismiss(animated: true) }
    }

    nonisolated func turnBasedMatchmakerViewController(_ viewController: GKTurnBasedMatchmakerViewController, didFailWithError error: Error) {
        Task { @MainActor in
            viewController.dismiss(animated: true)
            self.game?.showOnlineNote("ما قدرنا نفتح Game Center. تأكد من الإنترنت وجرب مرة ثانية.")
        }
    }
}

extension GameCenter: GKLocalPlayerListener {
    nonisolated func player(_ player: GKPlayer, receivedTurnEventFor match: GKTurnBasedMatch, didBecomeActive: Bool) {
        Task { @MainActor in
            Self.dismissMatchmaker()
            self.handle(match, activated: didBecomeActive)
        }
    }

    nonisolated func player(_ player: GKPlayer, matchEnded match: GKTurnBasedMatch) {
        Task { @MainActor in self.handle(match, activated: false) }
    }
}
