import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var summaries: [ProjectSummary] = []
    @Published var activeModel: CADModel?
    @Published var errorMessage: String?
    @Published var isBusy = false

    let store: DocumentStore

    init(store: DocumentStore = DocumentStore()) {
        self.store = store
        refresh()
    }

    func refresh() {
        do {
            summaries = try store.summaries()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createProject(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let project = Project(name: trimmed.isEmpty ? "Untitled Study" : trimmed)
        do {
            try store.save(project)
            openProject(project)
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func open(_ summary: ProjectSummary) {
        do {
            let project = try store.load(id: summary.id)
            openProject(project)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func openSample() {
        if let existing = summaries.first(where: { $0.isSample }) {
            open(existing)
            return
        }
        let project = SampleProject.make()
        do {
            try store.save(project)
            openProject(project)
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func openProject(_ project: Project) {
        activeModel = CADModel(project: project, store: store)
    }

    func closeActive() {
        activeModel?.saveNow()
        activeModel = nil
        refresh()
    }

    func delete(_ summary: ProjectSummary) {
        if activeModel?.project.id == summary.id {
            activeModel = nil
        }
        do {
            try store.delete(id: summary.id)
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func rename(_ summary: ProjectSummary, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            var project = try store.load(id: summary.id)
            project.name = trimmed
            project.modifiedAt = Date()
            try store.save(project)
            if activeModel?.project.id == project.id {
                activeModel?.project.name = trimmed
            }
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func duplicate(_ summary: ProjectSummary) {
        do {
            let project = try store.load(id: summary.id)
            _ = try store.duplicate(project)
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
