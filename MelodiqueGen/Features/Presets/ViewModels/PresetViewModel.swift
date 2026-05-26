import Foundation

// MARK: - PresetViewModel

/// Manages built-in and user-created parameter presets.
///
/// Custom presets are persisted as JSON via a `PersistenceProviding`
/// implementation. Built-in presets are read-only and always available.
@Observable
@MainActor
final class PresetViewModel {

    // MARK: - Dependencies

    private let persistence: any PersistenceProviding

    // MARK: - State

    /// Factory presets shipped with the app (read-only).
    var builtInPresets: [Preset] = Preset.builtIns

    /// User-created presets loaded from disk.
    var customPresets: [Preset] = []

    /// The ID of the currently selected preset, if any.
    var selectedPresetID: UUID?

    // MARK: - Constants

    private static let customPresetsKey = "customPresets"

    // MARK: - Init

    init(persistence: any PersistenceProviding) {
        self.persistence = persistence
    }

    // MARK: - Public API

    /// Loads custom presets from persistent storage.
    func loadCustomPresets() {
        customPresets = (try? persistence.load(forKey: Self.customPresetsKey)) ?? []
    }

    /// Creates and persists a new custom preset.
    func saveCustomPreset(name: String, parameters: GeneratorParameters) {
        let preset = Preset(name: name, parameters: parameters, isBuiltIn: false)
        customPresets.append(preset)
        try? persistence.save(customPresets, forKey: Self.customPresetsKey)
    }

    /// Deletes a custom preset and persists the change.
    func deleteCustomPreset(_ preset: Preset) {
        customPresets.removeAll { $0.id == preset.id }
        try? persistence.save(customPresets, forKey: Self.customPresetsKey)
    }
}
