import SwiftUI

struct ParameterSliderView: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let color: Color
    var formatter: (Double) -> String
    
    var body: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text(formatter(value))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
            }
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Track background
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                    
                    // Track fill
                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.sm)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.2), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geometry.size.width * normalizedValue), height: 8)
                    
                    // Thumb
                    Circle()
                        .fill(Color.white)
                        .frame(width: 20, height: 20)
                        .shadow(color: color.opacity(0.5), radius: 5)
                        .offset(x: max(0, min(geometry.size.width * normalizedValue - 10, geometry.size.width - 20)))
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let newValue = Double(gesture.location.x / geometry.size.width) * (range.upperBound - range.lowerBound) + range.lowerBound
                            value = min(max(newValue, range.lowerBound), range.upperBound)
                        }
                )
            }
            .frame(height: 20)
        }
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(Text(formatter(value)))
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) / 20.0
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
        }
    }
    
    private var normalizedValue: CGFloat {
        return CGFloat((value - range.lowerBound) / (range.upperBound - range.lowerBound))
    }
}
