import StoreKit
import SwiftUI

// MARK: - StoreManager

/// Manages in-app purchases and product fetching using StoreKit 2.
@Observable
final class StoreManager: @unchecked Sendable {
    
    // MARK: - Constants
    
    static let proProductID = "com.melodiquegen.pro"
    
    // MARK: - State
    
    private(set) var isProUnlocked: Bool = false
    private(set) var proProduct: Product?
    private(set) var purchaseState: PurchaseState = .idle
    
    private var transactionListener: Task<Void, Never>?
    
    // MARK: - PurchaseState
    
    enum PurchaseState: Sendable, Equatable {
        case idle
        case loading
        case purchasing
        case purchased
        case failed(String)
    }
    
    // MARK: - Init & Lifecycle
    
    init() {
        transactionListener = listenForTransactions()
        
        Task {
            await checkEntitlements()
        }
    }
    
    deinit {
        transactionListener?.cancel()
    }
    
    // MARK: - Public API
    
    @MainActor
    func loadProducts() async {
        purchaseState = .loading
        do {
            proProduct = try await Product.products(for: [Self.proProductID]).first
            purchaseState = .idle
        } catch {
            purchaseState = .failed(error.localizedDescription)
        }
    }
    
    @MainActor
    func purchase() async throws {
        guard let product = proProduct else {
            throw AppError.purchaseFailed(underlying: NSError(domain: "StoreManager", code: 0, userInfo: [NSLocalizedDescriptionKey: "Product not loaded"]))
        }
        
        purchaseState = .purchasing
        
        do {
            let result = try await product.purchase()
            
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                isProUnlocked = true
                purchaseState = .purchased
                await transaction.finish()
            case .userCancelled:
                purchaseState = .idle
            case .pending:
                purchaseState = .idle
            @unknown default:
                purchaseState = .idle
            }
        } catch {
            purchaseState = .failed(error.localizedDescription)
            throw AppError.purchaseFailed(underlying: error)
        }
    }
    
    @MainActor
    func restorePurchases() async {
        purchaseState = .loading
        await checkEntitlements()
        // Wait briefly for UI feedback if it succeeded quickly
        if isProUnlocked {
            purchaseState = .purchased
        } else {
            purchaseState = .idle
        }
    }
    
    // MARK: - Private Core Logic
    
    private func checkEntitlements() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.proProductID {
                await MainActor.run {
                    self.isProUnlocked = true
                }
                // Don't finish currentEntitlements here.
            }
        }
    }
    
    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached {
            for await result in Transaction.updates {
                if case .verified(let transaction) = result,
                   transaction.productID == Self.proProductID {
                    await MainActor.run {
                        self.isProUnlocked = true
                    }
                    await transaction.finish()
                }
            }
        }
    }
    
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value):
            return value
        case .unverified(_, let error):
            throw AppError.purchaseFailed(underlying: error)
        }
    }
}
