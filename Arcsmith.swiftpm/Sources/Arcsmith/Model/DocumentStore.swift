import Foundation

enum DocumentStoreError: LocalizedError {
    case createDirectory(String)
    case read(String)
    case write(String)

    var errorDescription: String? {
        switch self {
        case let .createDirectory(message): return "Could not prepare local storage: \(message)"
        case let .read(message): return "Could not open the project: \(message)"
        case let .write(message): return "Could not save the project: \(message)"
        }
    }
}

/// All project data lives in the app's own Documents folder. Nothing is sent
/// anywhere and no network framework is linked.
final class DocumentStore {
    let rootURL: URL

    init(fileManager: FileManager = .default) {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        rootURL = documents.appendingPathComponent("Arcsmith", isDirectory: true)
    }

    private var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    func prepare() throws {
        do {
            try FileManager.default.createDirectory(
                at: rootURL,
                withIntermediateDirectories: true,
                attributes: nil
            )
        } catch {
            throw DocumentStoreError.createDirectory(error.localizedDescription)
        }
    }

    func fileURL(for id: UUID) -> URL {
        rootURL.appendingPathComponent("\(id.uuidString).arcsmith")
    }

    func save(_ project: Project) throws {
        try prepare()
        do {
            let data = try encoder.encode(project)
            try data.write(to: fileURL(for: project.id), options: .atomic)
        } catch {
            throw DocumentStoreError.write(error.localizedDescription)
        }
    }

    func load(id: UUID) throws -> Project {
        do {
            let data = try Data(contentsOf: fileURL(for: id))
            return try decoder.decode(Project.self, from: data)
        } catch {
            throw DocumentStoreError.read(error.localizedDescription)
        }
    }

    func loadAll() throws -> [Project] {
        try prepare()
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: rootURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        var projects: [Project] = []
        for url in urls where url.pathExtension.lowercased() == "arcsmith" {
            if let data = try? Data(contentsOf: url),
               let project = try? decoder.decode(Project.self, from: data) {
                projects.append(project)
            }
        }
        return projects.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    func summaries() throws -> [ProjectSummary] {
        try loadAll().map { project in
            ProjectSummary(
                id: project.id,
                name: project.name,
                modifiedAt: project.modifiedAt,
                createdAt: project.createdAt,
                bodyCount: project.bodies.count,
                triangleCount: project.triangleCount,
                isSample: project.isSample
            )
        }
    }

    func delete(id: UUID) throws {
        let url = fileURL(for: id)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            throw DocumentStoreError.write(error.localizedDescription)
        }
    }

    func duplicate(_ project: Project) throws -> Project {
        var copy = project
        copy.id = UUID()
        copy.name = project.name + " copy"
        copy.createdAt = Date()
        copy.modifiedAt = Date()
        copy.isSample = false
        try save(copy)
        return copy
    }

    /// A predictable, shareable location for exported models.
    func exportURL(name: String, ext: String) -> URL {
        let safeName = name
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
        return FileManager.default.temporaryDirectory
            .appendingPathComponent("\(safeName).\(ext)")
    }
}
