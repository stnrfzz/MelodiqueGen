import SwiftUI

// MARK: - SequencerView

/// The main application screen that composes all UI components:
/// header, piano roll, waveform visualizer, transport bar, and control panel.
///
/// Sheet presentations handle presets, paywall, MIDI export sharing,
/// and error alerts.
struct SequencerView: View {

    // MARK: - Dependencies

    @Bindable var viewModel: SequencerViewModel
    var presetViewModel: PresetViewModel

    // MARK: - Local State

    @State private var showPresets = false
    @State private var showControls = false

    // MARK: - Body

    var body: some View {
        ZStack {
            // ── Background ──────────────────────────────────────────
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Header ──────────────────────────────────────────
                headerBar
                    .padding(.horizontal, AppTheme.Spacing.md)
                    .padding(.top, AppTheme.Spacing.sm)

                // ── Piano Roll ──────────────────────────────────────
                pianoRollSection
                    .padding(.horizontal, AppTheme.Spacing.sm)
                    .padding(.top, AppTheme.Spacing.sm)

                // ── Waveform ────────────────────────────────────────
                WaveformView(
                    data: viewModel.waveformData,
                    isAnimating: viewModel.isPlaying
                )
                .frame(height: 40)
                .padding(.horizontal, AppTheme.Spacing.md)
                .opacity(viewModel.isPlaying ? 1.0 : 0.0)
                .animation(.easeInOut(duration: 0.3), value: viewModel.isPlaying)

                // ── Transport Bar ───────────────────────────────────
                TransportBarView(
                    isPlaying: Binding(
                        get: { viewModel.isPlaying },
                        set: { _ in viewModel.togglePlayPause() }
                    ),
                    isLooping: Binding(
                        get: { viewModel.isLooping },
                        set: { viewModel.isLooping = $0 }
                    ),
                    bpm: Binding(
                        get: { viewModel.bpm },
                        set: { viewModel.bpm = $0 }
                    ),
                    currentBeat: viewModel.currentBeat,
                    isProUnlocked: viewModel.isProUnlocked,
                    onGenerate: { viewModel.regenerate() },
                    onStop: { viewModel.stop() },
                    onExport: { viewModel.exportMIDI() }
                )
                .padding(.horizontal, AppTheme.Spacing.md)
                .padding(.vertical, AppTheme.Spacing.sm)

                // ── Controls Toggle ─────────────────────────────────
                controlsToggleButton

                // ── Inline Control Panel (collapsible) ──────────────
                if showControls {
                    ControlPanelView(
                        selectedRoot: Binding(
                            get: { viewModel.parameters.scale.root },
                            set: { viewModel.parameters.scale = Scale(root: $0, type: viewModel.parameters.scale.type) }
                        ),
                        selectedScale: Binding(
                            get: { viewModel.parameters.scale.type },
                            set: { viewModel.parameters.scale = Scale(root: viewModel.parameters.scale.root, type: $0) }
                        ),
                        density: $viewModel.parameters.density,
                        chaos: $viewModel.parameters.chaos,
                        octaveRangeMin: Binding(
                            get: { Double(viewModel.parameters.octaveRange.lowerBound) },
                            set: {
                                let lower = Int($0)
                                let upper = max(lower, viewModel.parameters.octaveRange.upperBound)
                                viewModel.parameters.octaveRange = lower...upper
                            }
                        ),
                        octaveRangeMax: Binding(
                            get: { Double(viewModel.parameters.octaveRange.upperBound) },
                            set: {
                                let upper = Int($0)
                                let lower = min(viewModel.parameters.octaveRange.lowerBound, upper)
                                viewModel.parameters.octaveRange = lower...upper
                            }
                        ),
                        attack: $viewModel.attack,
                        decay: $viewModel.decay,
                        sustain: $viewModel.sustain,
                        release: $viewModel.release,
                        selectedWaveform: $viewModel.selectedWaveform
                    )
                    .frame(maxHeight: 300)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }

        // ── Sheets ──────────────────────────────────────────────────
        .sheet(isPresented: $showPresets) {
            PresetListView(
                viewModel: presetViewModel,
                currentParameters: viewModel.parameters,
                onSelect: { preset in
                    presetViewModel.selectedPresetID = preset.id
                    viewModel.applyPreset(preset)
                }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $viewModel.showPaywall) {
            PaywallView(storeManager: viewModel.storeManager)
        }
        .sheet(isPresented: $viewModel.showExportSheet) {
            if let url = viewModel.exportURL {
                ShareSheetView(url: url)
            }
        }

        // ── Error Alert ─────────────────────────────────────────────
        .alert(
            item: $viewModel.currentError
        ) { error in
            Alert(
                title: Text(error.errorDescription ?? "Error"),
                message: Text(error.recoverySuggestion ?? "Please try again."),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    // MARK: - Header Bar

    private var headerBar: some View {
        HStack {
            Text("MelodiqueGen")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            // Seed display — tap to copy
            if !viewModel.currentSeed.isEmpty {
                Button(action: {
                    UIPasteboard.general.string = viewModel.currentSeed
                    HapticService.light()
                }) {
                    Text("🌱 \(viewModel.currentSeed.prefix(8))…")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }

            // Preset button
            Button(action: {
                showPresets = true
            }) {
                Image(systemName: "slider.horizontal.3")
                    .font(.title3)
                    .foregroundStyle(AppTheme.textPrimary)
                    .frame(width: 44, height: 44)
            }
        }
    }

    // MARK: - Piano Roll Section

    private var pianoRollSection: some View {
        Group {
            if let pattern = viewModel.currentPattern {
                PianoRollCanvasView(
                    events: pattern.events,
                    totalBeats: pattern.totalBeats,
                    noteRange: viewModel.noteRange,
                    currentBeat: viewModel.currentBeat,
                    isPlaying: viewModel.isPlaying,
                    activeNoteIDs: viewModel.activeNoteIDs
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.CornerRadius.md))
                .glassCard(cornerRadius: AppTheme.CornerRadius.md)
            } else {
                // Empty state placeholder
                VStack(spacing: AppTheme.Spacing.md) {
                    Image(systemName: "wand.and.sparkles")
                        .font(.system(size: 48))
                        .foregroundStyle(AppTheme.textSecondary.opacity(0.5))

                    Text("Tap Generate to create a melody")
                        .font(.callout)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .glassCard(cornerRadius: AppTheme.CornerRadius.md)
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Controls Toggle Button

    private var controlsToggleButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                showControls.toggle()
            }
        }) {
            HStack(spacing: AppTheme.Spacing.xs) {
                Image(systemName: showControls ? "chevron.down" : "chevron.up")
                    .font(.caption2)
                Text("Controls")
                    .font(.caption)
            }
            .foregroundStyle(AppTheme.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppTheme.Spacing.xs)
        }
    }
}

// MARK: - ShareSheetView

/// A minimal UIKit wrapper for `UIActivityViewController`.
struct ShareSheetView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) { }
}
