import Foundation
import Observation
import StoreKit

/// 広告を消す買い切り（StoreKit 2）
@Observable
final class Purchases {
    /// App Store Connect で作る「非消耗型」の製品ID（本人が作る）
    static let removeAdsID = "com.fumiakiMogi777.AoOniTan.removeads"

    private(set) var removeAdsProduct: Product?
    private(set) var isAdFree: Bool
    private(set) var isWorking = false
    private(set) var message: String?

    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let cacheKey = "ao.adFree"

    init() {
        // 起動直後に広告が一瞬出ないよう、前回の結果を先に使う
        isAdFree = UserDefaults.standard.bool(forKey: "ao.adFree")
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refresh()
                }
            }
        }
    }

    func start() async {
        await loadProduct()
        await refresh()
    }

    func loadProduct() async {
        guard removeAdsProduct == nil else { return }
        removeAdsProduct = try? await Product.products(for: [Self.removeAdsID]).first
    }

    /// いま持っている権利を確かめる
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.removeAdsID, t.revocationDate == nil {
                owned = true
            }
        }
        setAdFree(owned)
    }

    func buy() async {
        guard let product = removeAdsProduct else {
            message = "いまは購入できません。少しあとでもう一度。"
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let t) = verification {
                    await t.finish()
                    setAdFree(true)
                    message = "広告を消しました。ありがとう！"
                } else {
                    message = "購入を確かめられませんでした。"
                }
            case .pending:
                message = "購入の承認待ちです。"
            case .userCancelled:
                message = nil
            @unknown default:
                message = nil
            }
        } catch {
            message = "購入できませんでした。"
        }
    }

    /// 購入の復元
    func restore() async {
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
            await refresh()
            message = isAdFree ? "購入を復元しました。" : "復元できる購入は見つかりませんでした。"
        } catch {
            message = "復元できませんでした。"
        }
    }

    private func setAdFree(_ value: Bool) {
        isAdFree = value
        defaults.set(value, forKey: cacheKey)
    }
}
