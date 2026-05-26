import Foundation

// MARK: - PersistenceProviding

/// Abstraction for key-value persistence of `Codable` objects.
///
/// Implementations store and retrieve data by a string key,
/// enabling dependency injection and testability.
protocol PersistenceProviding: Sendable {

    /// Encodes and persists a value for the given key.
    func save<T: Encodable & Sendable>(_ value: T, forKey key: String) throws

    /// Decodes and returns the value for the given key, or `nil` if not found.
    func load<T: Decodable & Sendable>(forKey key: String) throws -> T?

    /// Removes the persisted data for the given key.
    func delete(forKey key: String) throws
}

// MARK: - JSONPersistenceProvider

/// A file-based persistence provider that stores JSON files
/// in the app's Application Support directory.
///
/// Automatically creates the storage directory on first write.
/// Uses `JSONEncoder` with `.prettyPrinted` and `.sortedKeys` for
/// deterministic, human-readable output.
struct JSONPersistenceProvider: PersistenceProviding {

    /// The subdirectory name inside Application Support.
    private let directoryName: String

    /// Creates a provider that stores files under a named subdirectory.
    ///
    /// - Parameter directoryName: The subdirectory name.
    ///   Defaults to `"MelodiqueGen"`.
    init(directoryName: String = "MelodiqueGen") {
        self.directoryName = directoryName
    }

    // MARK: - PersistenceProviding

    func save<T: Encodable & Sendable>(_ value: T, forKey key: String) throws {
        let fileURL = try fileURL(forKey: key)
        try ensureDirectoryExists(at: fileURL.deletingLastPathComponent())

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(value)
        try data.write(to: fileURL, options: .atomic)
    }

    func load<T: Decodable & Sendable>(forKey key: String) throws -> T? {
        let fileURL = try fileURL(forKey: key)

        guard FileManager.default.fileExists(atPath: fileURL.path()) else {
            return nil
        }

        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }

    func delete(forKey key: String) throws {
        let fileURL = try fileURL(forKey: key)

        guard FileManager.default.fileExists(atPath: fileURL.path()) else {
            return
        }

        try FileManager.default.removeItem(at: fileURL)
    }

    // MARK: - Private Helpers

    /// Returns the file URL for a given key inside the storage directory.
    private func fileURL(forKey key: String) throws -> URL {
        let appSupportURL = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return appSupportURL
            .appendingPathComponent(directoryName, isDirectory: true)
            .appendingPathComponent("\(key).json")
    }

    /// Creates the directory at the given URL if it doesn't already exist.
    private func ensureDirectoryExists(at url: URL) throws {
        guard !FileManager.default.fileExists(atPath: url.path()) else { return }
        try FileManager.default.createDirectory(
            at: url,
            withIntermediateDirectories: true
        )
    }
}
