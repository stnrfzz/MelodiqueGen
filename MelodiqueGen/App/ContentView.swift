// ContentView.swift
// MelodiqueGen
//
// Root view that creates all service dependencies and passes them
// to the SequencerView through its ViewModels.

import SwiftUI

struct ContentView: View {

    // MARK: - State

    @State private var viewModel: SequencerViewModel
    @State private var presetViewModel: PresetViewModel

    // MARK: - Init

    init() {
        // ── Services ────────────────────────────────────────────────
        let grooveGenerator = GrooveGenerator()
        let synthesizer = Synthesizer()
        let audioEngine = AudioEngine(synthesizer: synthesizer)
        let sequencer = Sequencer(synthesizer: synthesizer)
        let midiExporter = MIDIExporter()
        let storeManager = StoreManager()
        let persistence = JSONPersistenceProvider()

        // ── ViewModels ──────────────────────────────────────────────
        _viewModel = State(initialValue: SequencerViewModel(
            grooveGenerator: grooveGenerator,
            audioEngine: audioEngine,
            synthesizer: synthesizer,
            sequencer: sequencer,
            midiExporter: midiExporter,
            storeManager: storeManager
        ))

        _presetViewModel = State(initialValue: PresetViewModel(
            persistence: persistence
        ))
    }

    // MARK: - Body

    var body: some View {
        SequencerView(
            viewModel: viewModel,
            presetViewModel: presetViewModel
        )
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
}
