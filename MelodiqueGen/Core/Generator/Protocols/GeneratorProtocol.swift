import Foundation

protocol GrooveGenerating {
    func generate(with parameters: GeneratorParameters) -> GroovePattern
    func regenerate(pattern: GroovePattern) -> GroovePattern
}
