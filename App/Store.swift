import StoreKit
import QuizCore

/// In-app purchases: one non-consumable pack per paid category, plus one that opens everything.
@MainActor
final class Store: ObservableObject {
    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var owned: Set<String> = []
    @Published var busy: String?
    @Published var message: String?
    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await self?.refresh()
            }
        }
        Task { await load(); await refresh() }
    }

    deinit { updates?.cancel() }

    func load() async {
        do {
            let list = try await Product.products(for: Catalog.productIDs)
            products = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
        } catch {
            message = "ما قدرنا نحمّل الأسعار. تأكد من الإنترنت."
        }
    }

    func refresh() async {
        var set = Set<String>()
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.revocationDate == nil { set.insert(t.productID) }
        }
        owned = set
    }

    func price(_ id: String) -> String? { products[id]?.displayPrice }

    func buy(_ id: String) async {
        guard let product = products[id] else {
            message = "المنتج مو متاح حاليًا، جرب بعد شوي."
            await load()
            return
        }
        busy = id
        defer { busy = nil }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let t) = verification {
                    await t.finish()
                    await refresh()
                    message = "تم! استمتع بالأسئلة الجديدة."
                } else {
                    message = "ما قدرنا نتأكد من عملية الشراء."
                }
            case .pending:
                message = "عملية الشراء تنتظر الموافقة."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "ما تمت عملية الشراء. جرب مرة ثانية."
        }
    }

    func restore() async {
        busy = "restore"
        defer { busy = nil }
        do {
            try await AppStore.sync()
            await refresh()
            message = owned.isEmpty ? "ما لقينا مشتريات سابقة لهذا الحساب." : "رجّعنا مشترياتك."
        } catch {
            message = "ما قدرنا نرجّع المشتريات. جرب مرة ثانية."
        }
    }
}
