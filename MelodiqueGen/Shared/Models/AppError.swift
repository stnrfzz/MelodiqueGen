import Foundation

// MARK: - AppError

/// Typed error cases for MelodiqueGen.
///
/// Conforms to `LocalizedError` for user-facing messages,
/// `Identifiable` for SwiftUI alert presentation, and
/// `Sendable` for safe cross-isolation usage.
///
/// Uses `@unchecked Sendable` because stored `any Error` values are not
/// inherently `Sendable`. In practice every concrete error type used with
/// these cases is value-typed and safe to transfer across isolation domains.
enum AppError: LocalizedError, Identifiable, @unchecked Sendable {

    /// The audio engine failed to start or encountered a runtime error.
    case audioEngineFailure(underlying: any Error)

    /// MIDI export encountered an error during file writing.
    case midiExportFailure(underlying: any Error)

    /// A parameter value is outside the expected domain.
    case invalidParameters(reason: String)

    /// A file-system operation (read, write, delete) failed.
    case fileSystemError(underlying: any Error)

    /// An in-app purchase transaction failed.
    case purchaseFailed(underlying: any Error)

    /// An unclassified error.
    case unknown(underlying: any Error)

    // MARK: - Identifiable

    var id: String { localizedDescription }

    // MARK: - LocalizedError

    var errorDescription: String? {
        switch self {
        case .audioEngineFailure:
            "Audio Engine Error"
        case .midiExportFailure:
            "MIDI Export Failed"
        case .invalidParameters(let reason):
            "Invalid Parameters: \(reason)"
        case .fileSystemError:
            "File System Error"
        case .purchaseFailed:
            "Purchase Failed"
        case .unknown:
            "Unexpected Error"
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .audioEngineFailure:
            "Try restarting the app. If the problem persists, check that no other app is using the audio output."
        case .midiExportFailure:
            "Ensure there is enough storage space and try exporting again."
        case .invalidParameters:
            "Reset the affected parameter to its default value."
        case .fileSystemError:
            "Check available storage space and app permissions, then try again."
        case .purchaseFailed:
            "Verify your payment method in Settings and try again."
        case .unknown:
            "Please restart the app. If the issue continues, contact support."
        }
    }
}
