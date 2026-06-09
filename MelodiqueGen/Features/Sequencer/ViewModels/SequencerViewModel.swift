import Foundation
import SwiftUI

// MARK: - SequencerViewModel

/// Central ViewModel that wires up melody generation, audio playback,
/// sequencing, MIDI export, and in-app purchase state.
///
/// All mutable state lives on `@MainActor`. Callbacks from the audio
/// layer are bridged to main via `Task { @MainActor in … }`.
@Observable
@MainActor
final class SequencerViewModel {

    // MARK: - Dependencies

    private let grooveGenerator: any GrooveGenerating
    private let audioEngine: any AudioEngineProviding
    private let synthesizer: Synthesizer
    private let sequencer: any SequencerProviding
    private let midiExporter: MIDIExporter
    let storeManager: StoreManager

    // MARK: - Published State

    /// The currently loaded melodic pattern (nil until first generation).
    var currentPattern: GroovePattern?

    /// Generation parameters — bound two-way from the control panel.
    var parameters: GeneratorParameters = .ambient

    /// Whether the sequencer is actively playing.
    var isPlaying: Bool = false

    /// Whether the sequencer loops at the end of the pattern.
    var isLooping: Bool = true {
        didSet { sequencer.isLooping = isLooping }
    }

    /// Current playback position in beats.
    var currentBeat: Double = 0

    /// Hex-encoded seed of the current pattern for display / sharing.
    var currentSeed: String = ""

    /// Latest audio waveform samples for the visualiser.
    var waveformData: [Float] = []

    /// IDs of notes that overlap `currentBeat` (used for active-glow).
    var activeNoteIDs: Set<UUID> = []

    /// Controls paywall sheet presentation.
    var showPaywall: Bool = false

    /// Controls MIDI export share-sheet presentation.
    var showExportSheet: Bool = false

    /// Temporary file URL of the last exported MIDI file.
    var exportURL: URL?

    /// Non-nil while an error should be displayed to the user.
    var currentError: AppError?

    /// True while a pattern is being generated (for loading indicator).
    var isGenerating: Bool = false

    /// Convenience accessors for binding parameters to the control panel.
    var bpm: Double {
        get { parameters.bpm }
        set {
            parameters.bpm = newValue
            sequencer.bpm = newValue
        }
    }


    // MARK: - Computed

    /// Convenience proxy for the store's Pro-unlock state.
    var isProUnlocked: Bool { storeManager.isProUnlocked }

    var noteRange: ClosedRange<Int> {
        return 36...42
    }

    // MARK: - Init

    init(
        grooveGenerator: any GrooveGenerating,
        audioEngine: any AudioEngineProviding,
        synthesizer: Synthesizer,
        sequencer: any SequencerProviding,
        midiExporter: MIDIExporter = MIDIExporter(),
        storeManager: StoreManager
    ) {
        self.grooveGenerator = grooveGenerator
        self.audioEngine = audioEngine
        self.synthesizer = synthesizer
        self.sequencer = sequencer
        self.midiExporter = midiExporter
        self.storeManager = storeManager

        // ── Sequencer callbacks → MainActor ─────────────────────────
        self.sequencer.onBeatUpdate = { [weak self] beat in
            Task { @MainActor in
                self?.currentBeat = beat
                self?.updateActiveNotes()
            }
        }

        self.sequencer.onPlaybackStateChange = { [weak self] playing in
            Task { @MainActor in
                self?.isPlaying = playing
            }
        }

        // ── Waveform visualisation callback ─────────────────────────
        if let concreteEngine = audioEngine as? AudioEngine {
            concreteEngine.waveformCallback = { [weak self] data in
                Task { @MainActor in
                    self?.waveformData = data
                }
            }
        }

        // ── Start audio engine ──────────────────────────────────────
        do {
            try audioEngine.start()
        } catch {
            currentError = .audioEngineFailure(underlying: error)
        }
    }

    deinit {
        audioEngine.stop()
    }

    // MARK: - Public Actions

    /// Generates a new melodic pattern using the current parameters.
    func generate() {
        isGenerating = true

        let pattern = grooveGenerator.generate(with: parameters)
        currentPattern = pattern
        currentSeed = SeedManager.encodeSeed(pattern.parameters.seed ?? 0)

        sequencer.setPattern(pattern)

        if isPlaying {
            sequencer.stop()
            sequencer.play()
        }

        isGenerating = false
        HapticService.success()
    }

    /// Assigns a fresh random seed and generates a new pattern.
    func regenerate() {
        parameters.seed = SeedManager.generateSeed()
        generate()
    }

    /// Toggles playback. Auto-generates a pattern if none exists yet.
    func togglePlayPause() {
        if currentPattern == nil {
            generate()
        }

        if isPlaying {
            sequencer.stop()
        } else {
            sequencer.play()
        }
    }

    /// Stops playback and resets position to the beginning.
    func stop() {
        sequencer.stop()
        currentBeat = 0
        activeNoteIDs = []
    }

    /// Exports the current pattern as a Standard MIDI File.
    ///
    /// If the user has not unlocked Pro, the paywall is shown instead.
    func exportMIDI() {
        guard storeManager.isProUnlocked else {
            showPaywall = true
            return
        }

        guard let pattern = currentPattern else { return }

        do {
            let tempDir = FileManager.default.temporaryDirectory
            let fileName = "MelodiqueGen_\(currentSeed).mid"
            let url = tempDir.appendingPathComponent(fileName)
            try midiExporter.export(pattern: pattern, to: url)
            exportURL = url
            showExportSheet = true
        } catch {
            currentError = .midiExportFailure(underlying: error)
        }
    }

    /// Applies a preset's parameters and optionally regenerates.
    func applyPreset(_ preset: Preset) {
        parameters = preset.parameters
        sequencer.bpm = parameters.bpm
        if currentPattern != nil {
            generate()
        }
    }

    // MARK: - Private

    /// Recomputes `activeNoteIDs` based on `currentBeat`.
    private func updateActiveNotes() {
        guard let events = currentPattern?.events else {
            activeNoteIDs = []
            return
        }

        activeNoteIDs = Set(
            events.filter { $0.startBeat <= currentBeat && $0.endBeat > currentBeat }
                  .map(\.id)
        )
    }


}
