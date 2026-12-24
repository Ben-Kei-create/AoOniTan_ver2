import SwiftUI

// Google Mobile Ads（SPM）を追加するまでは、何も表示しない。
// 追加のしかたは docs/BUILD.md の「広告」。

#if canImport(GoogleMobileAds)
import GoogleMobileAds
import UIKit

/// 画面の下に出す広告バー
struct AdBannerView: View {
    @EnvironmentObject private var adConsentManager: AdConsentManager
    @Environment(Purchases.self) private var purchases

    var body: some View {
        if adConsentManager.canRequestAds && !purchases.isAdFree {
            BannerViewContainer()
                .frame(height: 50)
                .frame(maxWidth: .infinity)
                .background(Color.white.opacity(0.9))
                .transition(.opacity)
        }
    }
}

private struct BannerViewContainer: UIViewRepresentable {
    typealias UIViewType = BannerView

    #if DEBUG
    /// Google のテスト用バナー（開発中は本番の広告を出さない）
    private let adUnitID = "ca-app-pub-3940256099942544/2435281174"
    #else
    private let adUnitID = "ca-app-pub-4859622277330192/6036798729"
    #endif

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = context.coordinator.rootVC
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        uiView.rootViewController = context.coordinator.rootVC
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject {
        var rootVC: UIViewController? {
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }?
                .rootViewController
        }
    }
}

#else

struct AdBannerView: View {
    var body: some View { EmptyView() }
}

#endif
