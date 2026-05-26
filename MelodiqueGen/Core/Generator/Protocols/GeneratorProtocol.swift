/// Abstracts melody generation for dependency injection and testability.
protocol MelodyGenerating: Sendable {
    func generate(with parameters: GeneratorParameters) -> MelodicPattern
    func regenerate(pattern: MelodicPattern) -> MelodicPattern
}
