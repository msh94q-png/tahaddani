import SwiftUI
import QuizCore

struct RootView: View {
    @EnvironmentObject var game: Game

    var body: some View {
        ZStack {
            Backdrop()
            ScrollView {
                VStack(spacing: 16) {
                    switch game.screen {
                    case .home: HomeView()
                    case .categories: CategoriesView()
                    case .names: NamesView()
                    case .enterCode: EnterCodeView()
                    case .play: PlayView()
                    case .handoff: HandoffView()
                    case .result: ResultView()
                    case .shop: ShopView()
                    case .waiting: WaitingView()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .transition(.opacity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(.white)
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var game: Game
    @EnvironmentObject var center: GameCenter

    var body: some View {
        Text("تحدّاني").font(.display(56)).foregroundStyle(Color.gold)
        Text("مسابقة واحد ضد واحد… مين فيكم أذكى؟").foregroundStyle(Color.muted)
        HeroView().padding(.vertical, 4)
        VStack(spacing: 14) {
            Button("تحدّى خويك أونلاين") { game.choose(mode: .online) }
                .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
            Button("تحدّي على نفس الجوال") { game.choose(mode: .local) }
                .buttonStyle(SlabButtonStyle())
            Button("أرسل تحدّي بكود") { game.choose(mode: .sendCode) }
                .buttonStyle(SlabButtonStyle(fill: .card, text: .white))
            Button("عندي كود تحدّي") { game.go(.enterCode) }
                .buttonStyle(SlabButtonStyle(fill: .card, text: .white))
            Button("المتجر") { game.go(.shop) }
                .buttonStyle(SlabButtonStyle(fill: .clear, text: .muted, height: 44))
        }
        if center.isAuthenticated {
            Button("مبارياتي الأونلاين") { center.showMatches() }
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.gold)
                .frame(minHeight: 44)
        }
    }
}

// MARK: - Categories

struct CategoriesView: View {
    @EnvironmentObject var game: Game
    @EnvironmentObject var store: Store
    @EnvironmentObject var center: GameCenter
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        BackButton { game.go(.home) }
        Text("اختر الموضوع").font(.display(32)).frame(maxWidth: .infinity, alignment: .leading)
        if game.mode == .online && !center.isAuthenticated {
            Panel {
                Text("للعب الأونلاين لازم تدخل Game Center من إعدادات الجوال.")
                    .multilineTextAlignment(.center)
                Button("سجّل دخول Game Center") { center.authenticate() }
                    .buttonStyle(SlabButtonStyle(fill: .coral, text: .white, height: 50))
            }
        }
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Catalog.categories) { c in
                let open = Catalog.isUnlocked(c.id, owned: store.owned)
                Button {
                    Feedback.tap()
                    game.category = c.id
                    if !open { game.go(.shop) }
                    else if game.mode == .online { center.startMatchmaking(category: c.id) }
                    else { game.go(.names) }
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(c.title).font(.system(size: 22, weight: .black, design: .rounded))
                            .multilineTextAlignment(.leading)
                        Text("\(game.bank.count(c.id)) سؤال").font(.system(size: 13, weight: .bold)).opacity(0.8)
                        Spacer(minLength: 0)
                        Label(open ? (c.isFree ? "مجانية" : "مفتوحة") : "مقفلة", systemImage: open ? "checkmark.circle.fill" : "lock.fill")
                            .font(.system(size: 13, weight: .heavy))
                            .padding(.horizontal, 10).padding(.vertical, 3)
                            .background(.black.opacity(0.14), in: Capsule())
                    }
                    .foregroundStyle(Color.navyText)
                    .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
                    .padding(14)
                    .background(Color(hex: c.color).opacity(open ? 1 : 0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Names

struct NamesView: View {
    @EnvironmentObject var game: Game
    @State private var a = ""
    @State private var b = ""
    @State private var error = ""
    private var two: Bool { game.mode == .local }

    var body: some View {
        BackButton { game.go(.categories) }
        Text(two ? "مين بيلعب؟" : "وش اسمك؟").font(.display(32)).frame(maxWidth: .infinity, alignment: .leading)
        NameField(title: two ? "اللاعب الأول" : "اسمك", text: $a, hint: "مثلًا: أبو فهد")
        if two { NameField(title: "اللاعب الثاني", text: $b, hint: "مثلًا: سعود") }
        Text(two ? "كل واحد يجاوب نفس الأسئلة بدوره، وفي الأخير نشوف مين جمع نقاط أكثر."
                 : "تجاوب 7 أسئلة، وبعدها يطلع لك كود ترسله لخويك عشان يجاوب نفس الأسئلة.")
            .font(.system(size: 15)).foregroundStyle(Color.muted)
        if !error.isEmpty { Text(error).foregroundStyle(Color.bad).bold() }
        Button("يلا نبدأ") {
            let x = a.trimmingCharacters(in: .whitespaces), y = b.trimmingCharacters(in: .whitespaces)
            guard !x.isEmpty else { error = "اكتب الاسم أول"; return }
            if two {
                guard !y.isEmpty else { error = "اكتب اسم اللاعب الثاني"; return }
                game.startLocal(x, y)
            } else {
                game.startSend(x)
            }
        }
        .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
        .onAppear { a = game.name1; b = game.name2 }
    }
}

struct NameField: View {
    let title: String
    @Binding var text: String
    let hint: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 17, weight: .heavy))
            TextField(hint, text: $text)
                .font(.system(size: 18))
                .padding(.horizontal, 14)
                .frame(minHeight: 56)
                .background(Color.bg2, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0x2A5F8C), lineWidth: 2))
                .onChange(of: text) { _, v in if v.count > 16 { text = String(v.prefix(16)) } }
                .submitLabel(.done)
        }
    }
}

// MARK: - Enter code

struct EnterCodeView: View {
    @EnvironmentObject var game: Game
    @State private var code = ""
    @State private var name = ""
    @State private var error = ""

    var body: some View {
        BackButton { game.go(.home) }
        Text("عندك كود تحدّي؟").font(.display(32)).frame(maxWidth: .infinity, alignment: .leading)
        VStack(alignment: .leading, spacing: 6) {
            Text("الكود").font(.system(size: 17, weight: .heavy))
            HStack {
                TextField("A1B2-5F-…", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .environment(\.layoutDirection, .leftToRight)
                Button {
                    if let s = UIPasteboard.general.string { code = s }
                } label: { Image(systemName: "doc.on.clipboard").font(.system(size: 20)) }
                    .frame(width: 44, height: 44)
                    .accessibilityLabel("لصق")
            }
            .font(.system(size: 18))
            .padding(.horizontal, 14)
            .frame(minHeight: 56)
            .background(Color.bg2, in: RoundedRectangle(cornerRadius: 14))
        }
        NameField(title: "اسمك", text: $name, hint: "مثلًا: سعود")
        if !error.isEmpty { Text(error).foregroundStyle(Color.bad).bold() }
        Button("اقبل التحدي") {
            guard let c = ChallengeCode(code) else { error = "الكود غلط، تأكد إنك نسخته كامل"; return }
            let n = name.trimmingCharacters(in: .whitespaces)
            guard !n.isEmpty else { error = "اكتب اسمك"; return }
            game.startReply(c, name: n)
        }
        .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
        Text("الصق الكود كامل مثل ما وصلك في الرسالة.").font(.system(size: 14)).foregroundStyle(Color.muted)
            .onAppear { name = game.name1 }
    }
}

// MARK: - Play

struct PlayView: View {
    @EnvironmentObject var game: Game

    var body: some View {
        if let q = game.currentQuestion, let p = game.currentPlayer {
            HStack {
                Text(p.name).lineLimit(1).font(.system(size: 16, weight: .heavy))
                    .padding(.horizontal, 14).padding(.vertical, 6)
                    .background(Color.player(game.current), in: Capsule())
                Spacer()
                Text("سؤال \(game.index + 1) من \(game.deck.count)").foregroundStyle(Color.muted)
                Spacer()
                Text("\(p.score) نقطة").bold().foregroundStyle(Color.gold)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.12))
                    Capsule().fill(game.timeLeft < 5 ? Color.bad : Color.gold)
                        .frame(width: g.size.width * game.timeLeft / Deck.seconds)
                        .animation(.linear(duration: 0.1), value: game.timeLeft)
                }
            }
            .frame(height: 12)
            Text("\(Int(game.timeLeft.rounded(.up)))").font(.display(22))

            VStack(alignment: .leading, spacing: 10) {
                Text(game.categoryInfo.title).font(.system(size: 13, weight: .heavy))
                    .padding(.horizontal, 10).padding(.vertical, 2)
                    .background(Color(hex: 0xE8EEF4), in: Capsule())
                    .foregroundStyle(Color(hex: 0x3C5A75))
                Text(q.text).font(.system(size: 25, weight: .heavy))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(Color.navyText)
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .leading)
            .padding(20)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 0, x: 0, y: 8)

            VStack(spacing: 12) {
                ForEach(q.options.indices, id: \.self) { i in
                    Button { game.answer(i) } label: {
                        Text(q.options[i]).frame(maxWidth: .infinity, alignment: .leading)
                            .multilineTextAlignment(.leading)
                    }
                    .buttonStyle(SlabButtonStyle(fill: fill(i, q), text: .white))
                    .opacity(game.revealed && i != q.answer && i != game.picked ? 0.45 : 1)
                    .disabled(game.revealed)
                }
            }
            .id(game.index)
        }
    }

    private func fill(_ i: Int, _ q: DeckQuestion) -> Color {
        guard game.revealed else { return .card }
        if i == q.answer { return .good }
        if i == game.picked { return .bad }
        return .card
    }
}

// MARK: - Handoff

struct HandoffView: View {
    @EnvironmentObject var game: Game
    var body: some View {
        let a = game.players[0], b = game.players[1]
        Panel {
            Text("خلص دور \(a.name)").font(.display(30))
            Text("جمع").foregroundStyle(Color.muted)
            Text("\(a.score)").font(.display(64)).foregroundStyle(Color.gold)
            Text("نقطة").foregroundStyle(Color.muted)
        }
        Panel {
            Text("الحين عط الجوال لـ \(b.name)\nبتطلع له نفس الأسئلة بالضبط… لا تغشّشه!")
                .multilineTextAlignment(.center)
            Button("أنا \(b.name)، جاهز") { game.secondPlayerReady() }
                .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
        }
    }
}

// MARK: - Waiting (online)

struct WaitingView: View {
    @EnvironmentObject var game: Game
    var body: some View {
        Panel {
            if let me = game.players.first {
                Text("جبت").foregroundStyle(Color.muted)
                Text("\(me.score)").font(.display(64)).foregroundStyle(Color.gold)
                Text("نقطة من \(Deck.maxScore)").foregroundStyle(Color.muted)
            }
        }
        Panel {
            if let note = game.onlineNote {
                Text(note).multilineTextAlignment(.center)
            } else {
                ProgressView().tint(.gold)
                Text("نرسل نتيجتك…")
            }
        }
        Button("الرئيسية") { game.go(.home) }
            .buttonStyle(SlabButtonStyle(fill: .card, text: .white))
    }
}

// MARK: - Result

struct ResultView: View {
    @EnvironmentObject var game: Game
    @State private var copied = false

    var body: some View {
        if game.mode == .sendCode, let code = game.challengeCode {
            sendResult(code)
        } else {
            duel
        }
    }

    private var sides: (PlayerRun, PlayerRun)? {
        guard let me = game.players.first else { return nil }
        if game.mode == .local, game.players.count > 1 { return (me, game.players[1]) }
        if let o = game.opponent { return (me, o) }
        return nil
    }

    @ViewBuilder private var duel: some View {
        if let pair = sides {
            let a = pair.0, b = pair.1
            let w = a.score == b.score ? -1 : (a.score > b.score ? 0 : 1)
            HStack(spacing: 10) {
                side(a, 0, win: w == 0)
                Text("ضد").font(.display(26)).foregroundStyle(Color.gold)
                side(b, 1, win: w == 1)
            }
            .padding(.top, 14)
            Text(w < 0 ? "تعادل!" : "\(w == 0 ? a.name : b.name) فاز!").font(.display(34)).foregroundStyle(Color.gold)
            if game.mode == .replyCode {
                let msg = "لعبت تحدّيك في «تحدّاني» 🔥\nأنا: \(a.score) نقطة — أنت: \(b.score) نقطة\n" +
                    (w < 0 ? "تعادلنا!" : w == 0 ? "غلبتك! 😎" : "غلبتني هالمرة… بس بردّها لك!")
                ShareLink(item: msg) { Label("أرسل النتيجة لخويك", systemImage: "square.and.arrow.up") }
                    .buttonStyle(SlabButtonStyle())
                Button("ردّ عليه بتحدّي جديد") { game.choose(mode: .sendCode) }
                    .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
            }
            if game.mode == .online {
                Button("تحدّي أونلاين جديد") { game.choose(mode: .online) }
                    .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
            }
            if game.mode == .local {
                Button("جولة ثانية") { game.playAgain() }
                    .buttonStyle(SlabButtonStyle(fill: .coral, text: .white))
            }
            Button("الرئيسية") { game.go(.home) }
                .buttonStyle(SlabButtonStyle(fill: .card, text: .white))
            answers(a, game.mode == .local ? b : nil)
        }
    }

    private func sendResult(_ code: ChallengeCode) -> some View {
        let msg = "تحدّيتك في لعبة «تحدّاني»! 🔥\nجبت \(code.score) نقطة في «\(game.categoryInfo.title)». تقدر تغلبني؟\n" +
            "افتح اللعبة واختر «عندي كود تحدّي» وحط هذا الكود:\n\(code.text)"
        return Group {
            Panel {
                Text("جبت").foregroundStyle(Color.muted)
                Text("\(code.score)").font(.display(64)).foregroundStyle(Color.gold)
                Text("نقطة من \(Deck.maxScore)").foregroundStyle(Color.muted)
            }
            Panel {
                Text("أرسل الكود لخويك").font(.display(28))
                Text("يفتح اللعبة، يختار «عندي كود تحدّي»، ويحط الكود. بتطلع له نفس أسئلتك بالضبط.")
                    .multilineTextAlignment(.center)
                Text(code.text)
                    .font(.system(size: 24, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Color.navyText)
                    .environment(\.layoutDirection, .leftToRight)
                    .frame(maxWidth: .infinity)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 14))
                    .textSelection(.enabled)
                ShareLink(item: msg) { Label("أرسل التحدي", systemImage: "square.and.arrow.up") }
                    .buttonStyle(SlabButtonStyle(fill: Color(hex: 0x25D366), text: Color(hex: 0x06301A)))
                Button(copied ? "تم النسخ" : "انسخ الرسالة") {
                    UIPasteboard.general.string = msg
                    copied = true
                }
                .buttonStyle(SlabButtonStyle())
            }
            Button("الرئيسية") { game.go(.home) }
                .buttonStyle(SlabButtonStyle(fill: .card, text: .white))
            if let me = game.players.first { answers(me, nil) }
        }
    }

    private func side(_ p: PlayerRun, _ i: Int, win: Bool) -> some View {
        VStack(spacing: 2) {
            Text(p.name).font(.system(size: 18, weight: .bold)).lineLimit(1)
            Text("\(p.score)").font(.display(52))
            Text("نقطة")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color.player(i), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.gold, lineWidth: win ? 4 : 0))
        .overlay(alignment: .top) {
            if win {
                Text("الفايز").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color.navyText)
                    .padding(.horizontal, 12).padding(.vertical, 2)
                    .background(Color.gold, in: Capsule())
                    .offset(y: -12)
            }
        }
        .opacity(win ? 1 : 0.85)
    }

    private func answers(_ a: PlayerRun, _ b: PlayerRun?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("الأسئلة").font(.display(28))
            ForEach(game.deck.indices, id: \.self) { i in
                let q = game.deck[i]
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(q.text).fixedSize(horizontal: false, vertical: true)
                        Text("الجواب: \(q.options[q.answer])").font(.system(size: 13)).foregroundStyle(Color.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    mark(a, i, 0)
                    if let b { mark(b, i, 1) }
                }
                .padding(12)
                .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.top, 8)
    }

    private func mark(_ p: PlayerRun, _ i: Int, _ who: Int) -> some View {
        let ok = p.results.indices.contains(i) && p.results[i]
        return Image(systemName: ok ? "checkmark" : "xmark")
            .font(.system(size: 13, weight: .black))
            .frame(width: 30, height: 30)
            .background(ok ? Color.good : Color.bad, in: Circle())
            .overlay(Circle().stroke(Color.player(who), lineWidth: 3))
            .accessibilityLabel("\(p.name): \(ok ? "صح" : "غلط")")
    }
}
