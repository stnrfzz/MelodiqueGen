import Foundation

// MARK: - Preset

/// A named, saveable snapshot of `GeneratorParameters`.
///
/// Built-in presets ship with the app; custom presets are
/// persisted via `PersistenceProviding`.
struct Preset: Identifiable, Codable, Sendable {
    let id: UUID
    let name: String
    let parameters: GeneratorParameters
    let isBuiltIn: Bool

    /// Creates a preset with an auto-generated UUID.
    init(name: String, parameters: GeneratorParameters, isBuiltIn: Bool) {
        self.id = UUID()
        self.name = name
        self.parameters = parameters
        self.isBuiltIn = isBuiltIn
    }

    // MARK: - Built-In Presets

    static let builtIns: [Preset] = [
        Preset(name: "Ambient", parameters: .ambient, isBuiltIn: true),
        Preset(name: "Rhythmic", parameters: .rhythmic, isBuiltIn: true),
        Preset(name: "Minimal", parameters: .minimal, isBuiltIn: true),
        Preset(name: "Chaotic", parameters: .chaotic, isBuiltIn: true),
    ]
}
