import SwiftUI
import QuizCore

struct ShopView: View {
    @EnvironmentObject var game: Game
    @EnvironmentObject var store: Store

    var body: some View {
        BackButton { game.go(game.mode == .online || game.category != 0 ? .categories : .home) }
        Text("المتجر").font(.display(32)).frame(maxWidth: .infinity, alignment: .leading)
        Text("اشترِ مرة وحدة وتبقى لك على طول. «معلومات عامة» مجانية.")
            .foregroundStyle(Color.muted).frame(maxWidth: .infinity, alignment: .leading)

        let allOwned = store.owned.contains(Catalog.allAccessID)
        row(title: "الباقة الكاملة", detail: "كل المواضيع، واللي بتنزل بعدين", id: Catalog.allAccessID,
            owned: allOwned, highlight: true)

        ForEach(Catalog.categories.filter { !$0.isFree }) { c in
            row(title: c.title, detail: "\(c.subtitle) · \(game.bank.count(c.id)) سؤال", id: c.productID!,
                owned: Catalog.isUnlocked(c.id, owned: store.owned), highlight: false,
                selected: c.id == game.category)
        }

        if let m = store.message {
            Text(m).bold().multilineTextAlignment(.center).foregroundStyle(Color.gold)
        }

        Button(store.busy == "restore" ? "لحظة…" : "استرجاع المشتريات") { Task { await store.restore() } }
            .buttonStyle(SlabButtonStyle(fill: .card, text: .white, height: 50))
            .disabled(store.busy != nil)
        Text("الدفع يكون عن طريق حسابك في Apple. ما نجمع أي بيانات عنك.")
            .font(.system(size: 13)).foregroundStyle(Color.muted).multilineTextAlignment(.center)
    }

    private func row(title: String, detail: String, id: String, owned: Bool, highlight: Bool, selected: Bool = false) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 18, weight: .heavy))
                Text(detail).font(.system(size: 14)).foregroundStyle(highlight ? Color(hex: 0xFFE3D8) : .muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if owned {
                Label("مفتوحة", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .heavy))
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .background(Color.good, in: RoundedRectangle(cornerRadius: 12))
            } else {
                Button {
                    Task { await store.buy(id) }
                } label: {
                    Text(store.busy == id ? "…" : (store.price(id) ?? "…"))
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(Color.navyText)
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background(Color.gold, in: RoundedRectangle(cornerRadius: 12))
                }
                .disabled(store.busy != nil)
                .accessibilityLabel("اشترِ \(title)")
            }
        }
        .padding(14)
        .background(highlight ? Color.coral : Color.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gold, lineWidth: selected ? 3 : 0))
    }
}
