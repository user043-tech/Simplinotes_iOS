import SwiftUI

// MARK: - Modell

struct Note: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var body: String
    var date = Date()
}

// MARK: - Speicher

final class NotesStore: ObservableObject {
    @Published var notes: [Note] {
        didSet { save() }
    }

    private let key = "notes"

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode([Note].self, from: data) {
            notes = decoded
        } else {
            notes = []
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(notes) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - Hauptansicht

struct ContentView: View {
    @StateObject private var store = NotesStore()
    @State private var showingNew = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.notes) { note in
                    NavigationLink(destination: NoteEditView(store: store, note: note)) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.title.isEmpty ? "Ohne Titel" : note.title)
                                .font(.headline)
                            Text(note.date, style: .date)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .onDelete { store.notes.remove(atOffsets: $0) }
            }
            .navigationTitle("Notizen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingNew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNew) {
                NavigationStack {
                    NoteEditView(store: store, note: nil)
                }
            }
        }
    }
}

// MARK: - Bearbeiten / Neue Notiz

struct NoteEditView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: NotesStore
    var note: Note?

    @State private var title: String
    @State private var text: String

    init(store: NotesStore, note: Note?) {
        self.store = store
        self.note = note
        _title = State(initialValue: note?.title ?? "")
        _text = State(initialValue: note?.body ?? "")
    }

    var body: some View {
        Form {
            TextField("Titel", text: $title)
            TextEditor(text: $text)
                .frame(minHeight: 250)
        }
        .navigationTitle(note == nil ? "Neue Notiz" : "Bearbeiten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Abbrechen") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Fertig") {
                    save()
                    dismiss()
                }
            }
        }
    }

    private func save() {
        if let note, let index = store.notes.firstIndex(where: { $0.id == note.id }) {
            store.notes[index].title = title
            store.notes[index].body = text
            store.notes[index].date = Date()
        } else {
            store.notes.insert(Note(title: title, body: text), at: 0)
        }
    }
}
