import SwiftUI

struct KnobView: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let color: Color
    var unit: String? = nil
    
    @State private var dragStartY: CGFloat = 0
    @State private var startValue: Double = 0
    
    var body: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            ZStack {
                // Background Arc
                ArcShape(startAngle: .degrees(135), endAngle: .degrees(405))
                    .stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                
                // Value Arc (Glow)
                ArcShape(startAngle: .degrees(135), endAngle: valueAngle)
                    .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .blur(radius: 3)
                    .opacity(0.6)
                
                // Value Arc
                ArcShape(startAngle: .degrees(135), endAngle: valueAngle)
                    .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                
                // Indicator
                Circle()
                    .fill(Color.white)
                    .frame(width: 6, height: 6)
                    .offset(x: 25)
                    .rotationEffect(valueAngle)
            }
            .frame(width: 70, height: 70)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if dragStartY == 0 {
                            dragStartY = gesture.startLocation.y
                            startValue = value
                        }
                        
                        let dragDistance = dragStartY - gesture.location.y
                        let sensitivity: CGFloat = 200.0 // 200pt = full range
                        let valueRange = range.upperBound - range.lowerBound
                        let delta = Double(dragDistance / sensitivity) * valueRange
                        
                        let newValue = min(max(startValue + delta, range.lowerBound), range.upperBound)
                        
                        if newValue != value {
                            if newValue == range.lowerBound || newValue == range.upperBound {
                                HapticService.light()
                            }
                            value = newValue
                        }
                    }
                    .onEnded { _ in
                        dragStartY = 0
                    }
            )
            
            VStack(spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                
                Text(formattedValue)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(AppTheme.textPrimary)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(Text(formattedValue))
        .accessibilityAdjustableAction { direction in
            let step = (range.upperBound - range.lowerBound) / 20.0
            switch direction {
            case .increment: value = min(value + step, range.upperBound)
            case .decrement: value = max(value - step, range.lowerBound)
            @unknown default: break
            }
        }
    }
    
    private var normalizedValue: Double {
        return (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }
    
    private var valueAngle: Angle {
        return .degrees(135 + (270 * normalizedValue))
    }
    
    private var formattedValue: String {
        let stringValue = unit == "s" ? ParameterFormatter.formatSeconds(value) : (unit == "%" ? ParameterFormatter.formatPercentage(value) : String(format: "%.2f", value))
        return stringValue
    }
}

// Helper Shape for the Arc
struct ArcShape: Shape {
    var startAngle: Angle
    var endAngle: Angle
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                    radius: rect.width / 2,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false)
        return path
    }
}
