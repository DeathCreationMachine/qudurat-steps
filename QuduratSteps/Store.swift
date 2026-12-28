import Foundation
import StoreKit

@MainActor
final class StoreManager: ObservableObject {
    static let productIds = [
        "com.abdulrahman.quduratsteps.plus.monthly",
        "com.abdulrahman.quduratsteps.plus.threemonths",
        "com.abdulrahman.quduratsteps.plus.yearly"
    ]
    @Published var products: [Product] = []
    @Published var loading = false
    @Published var message: String?

    func load() async {
        loading = true
        defer { loading = false }
        do {
            products = try await Product.products(for: Self.productIds)
                .sorted { $0.price < $1.price }
        } catch {
            products = []
            message = error.localizedDescription
        }
    }

    func purchase(_ product: Product, state: AppState) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    state.isPro = true
                    await transaction.finish()
                    hapticSuccess()
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            message = error.localizedDescription
        }
    }

    func restore(state: AppState) async {
        try? await AppStore.sync()
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.productIds.contains(transaction.productID) {
                state.isPro = true
            }
        }
    }
}
