import SwiftUI

struct ControlPanelView: View {
    @Binding var density: Double
    @Binding var chaos: Double
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: AppTheme.Spacing.md) {
                // Generation Section
                SectionHeader(title: "GENERATION")
                HStack(spacing: AppTheme.Spacing.xl) {
                    KnobView(label: "Density", value: $density, range: 0...1, color: AppTheme.primary, unit: "%")
                    KnobView(label: "Chaos", value: $chaos, range: 0...1, color: AppTheme.secondary, unit: "%")
                }
            }
            .padding(AppTheme.Spacing.xl)
            .glassCard()
        }
    }
}

struct SectionHeader: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.caption)
            .fontWeight(.bold)
            .foregroundStyle(AppTheme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, AppTheme.Spacing.sm)
    }
}
