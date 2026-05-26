import SwiftUI

struct TransportBarView: View {
    @Binding var isPlaying: Bool
    @Binding var isLooping: Bool
    @Binding var bpm: Double
    let currentBeat: Double
    let isProUnlocked: Bool
    let onGenerate: () -> Void
    let onStop: () -> Void
    let onExport: () -> Void
    
    @State private var isGenerating = false
    @State private var showingBPMTextField = false
    @State private var bpmText = ""
    @State private var dragStartBPM: Double = 0
    @State private var dragStartX: CGFloat = 0
    
    var body: some View {
        VStack(spacing: AppTheme.Spacing.sm) {
            HStack(spacing: AppTheme.Spacing.md) {
                // Play/Pause
                Button(action: {
                    HapticService.light()
                    withAnimation { isPlaying.toggle() }
                }) {
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.title2)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 44, height: 44)
                }
                .glassCard()
                .foregroundStyle(isPlaying ? AppTheme.primary : AppTheme.textPrimary)
                .accessibilityLabel(isPlaying ? "Pause" : "Play")
                
                // Stop
                Button(action: {
                    HapticService.light()
                    withAnimation { isPlaying = false }
                    onStop()
                }) {
                    Image(systemName: "stop.fill")
                        .font(.title2)
                        .frame(width: 44, height: 44)
                }
                .glassCard()
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityLabel("Stop")
                
                Spacer()
                
                // BPM Display
                if showingBPMTextField {
                    TextField("BPM", text: $bpmText, onCommit: {
                        if let newBPM = Double(bpmText) {
                            bpm = min(max(newBPM, 30), 300)
                        }
                        showingBPMTextField = false
                    })
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primary)
                    .frame(width: 100)
                    .glassCard()
                } else {
                    Text(ParameterFormatter.formatBPM(bpm))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(AppTheme.primary)
                        .frame(width: 100, height: 44)
                        .glassCard()
                        .onTapGesture {
                            bpmText = String(format: "%.0f", bpm)
                            showingBPMTextField = true
                        }
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { gesture in
                                    if dragStartX == 0 {
                                        dragStartX = gesture.startLocation.x
                                        dragStartBPM = bpm
                                    }
                                    let deltaX = gesture.location.x - dragStartX
                                    let newBPM = dragStartBPM + Double(deltaX / 5.0)
                                    bpm = min(max(newBPM, 30), 300)
                                }
                                .onEnded { _ in
                                    dragStartX = 0
                                }
                        )
                }
                
                Spacer()
                
                // Generate
                Button(action: {
                    HapticService.medium()
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                        isGenerating.toggle()
                    }
                    onGenerate()
                }) {
                    Image(systemName: "dice.fill")
                        .font(.title2)
                        .rotationEffect(.degrees(isGenerating ? 360 : 0))
                        .frame(width: 44, height: 44)
                }
                .glassCard()
                .foregroundStyle(AppTheme.secondary)
                .accessibilityLabel("Generate Melody")
                
                // Loop
                Button(action: {
                    HapticService.light()
                    withAnimation { isLooping.toggle() }
                }) {
                    Image(systemName: "repeat")
                        .font(.title2)
                        .frame(width: 44, height: 44)
                }
                .glassCard()
                .foregroundStyle(isLooping ? AppTheme.primary : AppTheme.textPrimary)
                .accessibilityLabel("Toggle Loop")
                
                // Export
                Button(action: {
                    HapticService.light()
                    onExport()
                }) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.title2)
                            .frame(width: 44, height: 44)
                        
                        if !isProUnlocked {
                            Text("PRO")
                                .font(.system(size: 8, weight: .bold))
                                .padding(2)
                                .background(AppTheme.accent)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .offset(x: 5, y: -5)
                        }
                    }
                }
                .glassCard()
                .foregroundStyle(AppTheme.textPrimary)
                .accessibilityLabel("Export MIDI")
            }
            
            // Position Display
            let bar = Int(currentBeat / 4) + 1
            let beat = Int(currentBeat.truncatingRemainder(dividingBy: 4)) + 1
            Text("Bar \(bar) / Beat \(beat)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}
