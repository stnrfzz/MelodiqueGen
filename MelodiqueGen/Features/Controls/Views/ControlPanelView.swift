import SwiftUI

struct ControlPanelView: View {
    @Binding var selectedRoot: NoteName
    @Binding var selectedScale: ScaleType
    @Binding var density: Double
    @Binding var chaos: Double
    @Binding var octaveRangeMin: Double
    @Binding var octaveRangeMax: Double
    @Binding var attack: Double
    @Binding var decay: Double
    @Binding var sustain: Double
    @Binding var release: Double
    @Binding var selectedWaveform: WaveformType
    
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: AppTheme.Spacing.md) {
                // Scale Section
                SectionHeader(title: "SCALE")
                ScaleSelectorView(selectedRoot: $selectedRoot, selectedScale: $selectedScale)
                
                // Generation Section
                SectionHeader(title: "GENERATION")
                HStack(spacing: AppTheme.Spacing.xl) {
                    KnobView(label: "Density", value: $density, range: 0...1, color: AppTheme.primary, unit: "%")
                    KnobView(label: "Chaos", value: $chaos, range: 0...1, color: AppTheme.secondary, unit: "%")
                }
                
                // Range Section
                SectionHeader(title: "RANGE")
                VStack {
                    ParameterSliderView(label: "Min Octave", value: $octaveRangeMin, range: 1...8, color: AppTheme.accent) { val in "C\(Int(val))" }
                    ParameterSliderView(label: "Max Octave", value: $octaveRangeMax, range: 1...8, color: AppTheme.accent) { val in "C\(Int(val))" }
                }
                
                // Envelope Section
                SectionHeader(title: "ENVELOPE")
                HStack(spacing: AppTheme.Spacing.md) {
                    KnobView(label: "A", value: $attack, range: 0.01...2.0, color: AppTheme.noteColors[0], unit: "s")
                    KnobView(label: "D", value: $decay, range: 0.01...2.0, color: AppTheme.noteColors[2], unit: "s")
                    KnobView(label: "S", value: $sustain, range: 0...1, color: AppTheme.noteColors[4], unit: "%")
                    KnobView(label: "R", value: $release, range: 0.01...5.0, color: AppTheme.noteColors[5], unit: "s")
                }
                
                // Waveform Section
                SectionHeader(title: "WAVEFORM")
                HStack(spacing: AppTheme.Spacing.md) {
                    ForEach(WaveformType.allCases) { waveform in
                        Button(action: {
                            HapticService.light()
                            selectedWaveform = waveform
                        }) {
                            Image(systemName: waveform.sfSymbolName)
                                .font(.title2)
                                .frame(width: 50, height: 50)
                                .background(selectedWaveform == waveform ? AppTheme.primary.opacity(0.2) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md))
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md)
                                        .stroke(selectedWaveform == waveform ? AppTheme.primary : AppTheme.textSecondary, lineWidth: selectedWaveform == waveform ? 2 : 1)
                                )
                                .shadow(color: selectedWaveform == waveform ? AppTheme.primary.opacity(0.5) : .clear, radius: 5)
                                .foregroundStyle(selectedWaveform == waveform ? AppTheme.primary : AppTheme.textSecondary)
                        }
                        .accessibilityLabel(waveform.displayName)
                    }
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
