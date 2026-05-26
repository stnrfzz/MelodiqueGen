import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) var dismiss
    var storeManager: StoreManager
    
    @State private var showConfetti: Bool = false
    @State private var purchaseTask: Task<Void, Never>?
    
    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()
            
            VStack {
                // Dismiss button
                HStack {
                    Spacer()
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding()
                    }
                }
                
                Spacer()
                
                // Main Card
                VStack(spacing: AppTheme.Spacing.lg) {
                    // Header
                    Text("✨")
                        .font(.system(size: 64))
                        .padding(.bottom, AppTheme.Spacing.sm)
                    
                    Text("Unlock MelodiqueGen Pro")
                        .font(.title)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(AppTheme.textPrimary)
                    
                    // Benefits
                    VStack(alignment: .leading, spacing: AppTheme.Spacing.md) {
                        benefitRow(icon: "square.and.arrow.up", text: "Export MIDI to any DAW", color: AppTheme.primary)
                        benefitRow(icon: "waveform.badge.plus", text: "More features coming soon", color: AppTheme.secondary)
                    }
                    .padding(.vertical, AppTheme.Spacing.md)
                    
                    // Purchase Button
                    purchaseButton
                    
                    // Restore link
                    Button("Restore Purchases") {
                        Task {
                            await storeManager.restorePurchases()
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                    .padding(.top, AppTheme.Spacing.sm)
                }
                .padding(AppTheme.Spacing.xl)
                .glassCard() // using the view modifier
                .padding(.horizontal, AppTheme.Spacing.lg)
                
                Spacer()
            }
            
            // Optional Confetti placeholder
            if showConfetti {
                Text("🎉")
                    .font(.system(size: 120))
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear {
            Task {
                await storeManager.loadProducts()
            }
        }
        .onChange(of: storeManager.purchaseState) { _, newState in
            if newState == .purchased {
                HapticService.success()
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                    showConfetti = true
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    dismiss()
                }
            } else if case .failed(_) = newState {
                HapticService.error()
            }
        }
        .onDisappear {
            purchaseTask?.cancel()
        }
    }
    
    private var purchaseButton: some View {
        Button(action: {
            purchaseTask = Task {
                try? await storeManager.purchase()
            }
        }) {
            HStack {
                if storeManager.purchaseState == .purchasing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .padding(.trailing, 8)
                }
                
                Text(purchaseButtonText)
                    .font(.headline)
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                LinearGradient(
                    colors: [AppTheme.primary, AppTheme.accent],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .foregroundStyle(.white)
            .clipShape(Capsule())
        }
        .disabled(storeManager.purchaseState == .purchasing || storeManager.purchaseState == .loading)
        .buttonStyle(.plain)
        .scaleEffect(storeManager.purchaseState == .purchasing ? 0.95 : 1.0)
        .animation(.easeInOut, value: storeManager.purchaseState)
    }
    
    private var purchaseButtonText: String {
        if let product = storeManager.proProduct {
            return "Unlock for \(product.displayPrice)"
        } else {
            return "Unlock for $2.99"
        }
    }
    
    private func benefitRow(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: AppTheme.Spacing.md) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 32)
            
            Text(text)
                .font(.body)
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}

#Preview {
    PaywallView(storeManager: StoreManager())
}
