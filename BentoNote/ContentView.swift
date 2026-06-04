import SwiftData
import SwiftUI
import CloudKit
import LocalAuthentication

//
//  ContentView.swift
//  BentoNote
//
//  Created by Orson on 04/06/2026.
//

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BentoList.timestamp) private var lists: [BentoList]
    @State private var showingAddList = false
    @State private var showingSettings = false
    @State private var showingTheme = false
    @State private var newListName = ""
    @AppStorage("appTheme") private var appTheme = "System"
    @AppStorage("faceIDEnabled") private var faceIDEnabled = false
    @AppStorage("useCustomTheme") private var useCustomTheme = false
    @AppStorage("activeThemeData") private var activeThemeData: Data = Data()
    @State private var isUnlocked = false

    /// Thème actif — nil si thème système
    var activeTheme: AppThemeConfig? {
        guard useCustomTheme, !activeThemeData.isEmpty else { return nil }
        return try? JSONDecoder().decode(AppThemeConfig.self, from: activeThemeData)
    }

    var body: some View {
        Group {
            if faceIDEnabled && !isUnlocked {
                lockScreen
            } else {
                mainView
            }
        }
    }

    // MARK: - Lock Screen
    private var lockScreen: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill")
                .font(.system(size: 80))
                .foregroundColor(.accentColor)
            Text("BentoNote est verrouillé")
                .font(.title2)
                .bold()
            Button("Déverrouiller avec Face ID") {
                authenticate()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { authenticate() }
    }

    // MARK: - Main View
    private var mainView: some View {
        NavigationSplitView {
            Group {
                if lists.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .navigationTitle("Bento Lists")
            .toolbar { toolbarItems }
            .alert("New List", isPresented: $showingAddList) {
                TextField("List Name", text: $newListName)
                Button("Cancel", role: .cancel) { newListName = "" }
                Button("Create") { addList() }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingTheme) {
                ThemeView()
            }
        } detail: {
            Text("Select a list")
        }
        // Mode clair/sombre selon les réglages
        .preferredColorScheme(
            appTheme == "Light" ? .light :
            appTheme == "Dark"  ? .dark  : nil
        )
        // Tint = couleur accent du thème si actif, sinon bleu iOS natif
        .tint(activeTheme.flatMap { Color(hex: $0.accentColorHex) })
    }

    // MARK: - Empty State
    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "square.stack.3d.up.fill")
                .font(.system(size: 60))
                .foregroundColor(.secondary.opacity(0.5))
            Text("Aucune liste pour le moment")
                .font(.headline)
                .foregroundColor(.secondary)
            Button("Créer ma première liste") {
                showingAddList = true
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - List Content
    private var listContent: some View {
        List {
            ForEach(lists) { list in
                NavigationLink {
                    BentoListView(list: list)
                } label: {
                    Text(list.name)
                }
            }
            .onDelete(perform: deleteLists)
        }
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            EditButton()
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            Button(action: { showingAddList = true }) {
                Label("Add List", systemImage: "plus")
            }
        }
        // Bottom bar : Thème (gauche) — Spacer — Réglages (droite)
        ToolbarItem(placement: .bottomBar) {
            Button(action: { showingTheme = true }) {
                Image(systemName: "paintpalette.fill")
            }
        }
        ToolbarItem(placement: .bottomBar) {
            Spacer()
        }
        ToolbarItem(placement: .bottomBar) {
            Button(action: { showingSettings = true }) {
                Image(systemName: "gearshape.fill")
            }
        }
    }

    // MARK: - Functions
    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Accéder à vos notes"
            ) { success, _ in
                if success { DispatchQueue.main.async { isUnlocked = true } }
            }
        } else {
            isUnlocked = true
        }
    }

    private func addList() {
        guard !newListName.isEmpty else { return }
        print("📱 BentoNote Log: Creating a new list named '\(newListName)'")
        withAnimation {
            let newList = BentoList(name: newListName)
            modelContext.insert(newList)
            try? modelContext.save()
            newListName = ""
            print("📱 BentoNote Log: List created and inserted into ModelContext")
        }
    }

    private func deleteLists(offsets: IndexSet) {
        print("📱 BentoNote Log: Deleting \(offsets.count) lists")
        withAnimation {
            for index in offsets { modelContext.delete(lists[index]) }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [BentoSpace.self, BentoList.self, BentoNoteModel.self],
            inMemory: true
        )
}

// MARK: - BentoListView

struct BentoListView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var list: BentoList

    @State private var showingAddNote = false
    @State private var noteToEdit: BentoNoteModel?
    @State private var searchText = ""

    var filteredNotes: [BentoNoteModel] {
        let notes = list.notes ?? []
        let sorted = notes.sorted {
            if $0.isPinned != $1.isPinned { return $0.isPinned }
            return $0.timestamp > $1.timestamp
        }
        if searchText.isEmpty { return sorted }
        return sorted.filter {
            $0.title.localizedCaseInsensitiveContains(searchText) ||
            $0.text.localizedCaseInsensitiveContains(searchText)
        }
    }

    let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(filteredNotes) { note in
                    BentoNoteCard(note: note)
                        .onTapGesture { noteToEdit = note }
                        .contextMenu {
                            Button(note.isPinned ? "Unpin" : "Pin") {
                                note.isPinned.toggle()
                            }
                            Button("Delete", role: .destructive) { delete(note) }
                        }
                }
            }
            .padding()
        }
        .navigationTitle(list.name)
        .searchable(text: $searchText)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    try? modelContext.save()
                    presentSharingController(for: list)
                }) {
                    Label("Share", systemImage: "person.badge.plus")
                }
            }
            ToolbarItem {
                Button(action: { showingAddNote = true }) {
                    Label("Add Note", systemImage: "square.and.pencil")
                }
            }
        }
        .sheet(isPresented: $showingAddNote) { EditNoteView(list: list, note: nil) }
        .sheet(item: $noteToEdit) { note in EditNoteView(list: list, note: note) }
    }

    private func presentSharingController(for list: BentoList) {
        let container = CKContainer(identifier: "iCloud.com.orson.BentoNote")
        let database = container.privateCloudDatabase
        let zoneName = "ListZone_\(list.id.uuidString)"
        let zone = CKRecordZone(zoneName: zoneName)
        let recordID = CKRecord.ID(
            recordName: "ListRecord_\(list.id.uuidString)",
            zoneID: zone.zoneID
        )
        let opZone = CKModifyRecordZonesOperation(
            recordZonesToSave: [zone],
            recordZoneIDsToDelete: nil
        )
        opZone.modifyRecordZonesResultBlock = { result in
            switch result {
            case .failure(let error):
                print("❌ BentoNote Error (Zone): \(error.localizedDescription)")
            case .success:
                print("📱 BentoNote Log: Zone prête.")
                database.fetch(withRecordID: recordID) { fetchedRecord, _ in
                    DispatchQueue.main.async {
                        let rootRecord: CKRecord
                        if let existing = fetchedRecord {
                            rootRecord = existing
                            print("📱 BentoNote Log: Record existant récupéré.")
                        } else {
                            let newRecord = CKRecord(
                                recordType: "BentoList",
                                recordID: recordID
                            )
                            newRecord["name"] = list.name as CKRecordValue
                            rootRecord = newRecord
                            print("📱 BentoNote Log: Nouveau record créé.")
                        }
                        if let shareRef = rootRecord.share {
                            database.fetch(withRecordID: shareRef.recordID) { shareRecord, _ in
                                DispatchQueue.main.async {
                                    if let existingShare = shareRecord as? CKShare {
                                        let controller = UICloudSharingController(
                                            share: existingShare,
                                            container: container
                                        )
                                        controller.delegate = CloudSharingDelegate.shared
                                        controller.availablePermissions = [
                                            .allowPublic, .allowReadOnly, .allowReadWrite
                                        ]
                                        presentController(controller)
                                    } else {
                                        presentNewShareController(
                                            rootRecord: rootRecord,
                                            container: container,
                                            database: database
                                        )
                                    }
                                }
                            }
                        } else {
                            presentNewShareController(
                                rootRecord: rootRecord,
                                container: container,
                                database: database
                            )
                        }
                    }
                }
            }
        }
        database.add(opZone)
    }

    private func presentNewShareController(
        rootRecord: CKRecord,
        container: CKContainer,
        database: CKDatabase
    ) {
        let listName = list.name
        let controller = UICloudSharingController { _, completion in
            let share = CKShare(rootRecord: rootRecord)
            share[CKShare.SystemFieldKey.title] = listName as CKRecordValue
            share[CKShare.SystemFieldKey.shareType] = "com.orson.BentoNote.list" as CKRecordValue
            let op = CKModifyRecordsOperation(
                recordsToSave: [rootRecord, share],
                recordIDsToDelete: nil
            )
            op.savePolicy = .changedKeys
            op.modifyRecordsResultBlock = { result in
                switch result {
                case .success:
                    print("📱 BentoNote Log: Share sauvegardé.")
                    completion(share, container, nil)
                case .failure(let error):
                    print("❌ BentoNote Error (Save): \(error.localizedDescription)")
                    completion(nil, container, error)
                }
            }
            database.add(op)
        }
        controller.delegate = CloudSharingDelegate.shared
        controller.availablePermissions = [.allowPublic, .allowReadOnly, .allowReadWrite]
        presentController(controller)
    }

    private func presentController(_ controller: UIViewController) {
        guard
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let root = scene.windows.first?.rootViewController
        else { return }
        var topVC = root
        while let presented = topVC.presentedViewController { topVC = presented }
        topVC.present(controller, animated: true)
    }

    private func delete(_ note: BentoNoteModel) {
        print("📱 BentoNote Log: Deleting note '\(note.title)'")
        withAnimation { modelContext.delete(note) }
    }
}

// MARK: - CloudSharingDelegate

final class CloudSharingDelegate: NSObject, UICloudSharingControllerDelegate {
    static let shared = CloudSharingDelegate()
    private override init() {}

    func cloudSharingController(
        _ csc: UICloudSharingController,
        failedToSaveShareWithError error: Error
    ) {
        print("❌ BentoNote Error: Failed to save share: \(error.localizedDescription)")
    }
    func itemTitle(for csc: UICloudSharingController) -> String? { "Shared Bento List" }
    func itemType(for csc: UICloudSharingController) -> String? { "com.orson.BentoNote.list" }
    func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
        print("📱 BentoNote Log: Share saved!")
    }
    func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
        print("📱 BentoNote Log: Stopped sharing.")
    }
}

// MARK: - BentoNoteCard

struct BentoNoteCard: View {
    let note: BentoNoteModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: note.isChecklist ? "checklist" : note.iconName)
                    .font(.title2)
                Spacer()
                if note.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                }
            }
            Text(note.title)
                .font(.headline)
                .lineLimit(1)
            if note.isChecklist {
                VStack(alignment: .leading, spacing: 4) {
                    let items = checklistItems
                    ForEach(items.prefix(3), id: \.text) { item in
                        HStack {
                            Image(systemName: item.isChecked
                                  ? "checkmark.circle.fill" : "circle")
                                .font(.caption2)
                            Text(item.text)
                                .font(.caption)
                                .strikethrough(item.isChecked)
                        }
                    }
                    if items.count > 3 { Text("...").font(.caption2) }
                }
            } else if !note.text.isEmpty {
                Text(note.text)
                    .font(.subheadline)
                    .opacity(0.8)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: cardHeight(for: note.cardSize))
        .background(Color(hex: note.colorHex) ?? Color.blue.opacity(0.3))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
    }

    private func cardHeight(for size: String) -> CGFloat {
        switch size {
        case "small":  return 120
        case "medium": return 160
        case "large":  return 220
        default:       return 120
        }
    }

    private var checklistItems: [(text: String, isChecked: Bool)] {
        note.checklistData.components(separatedBy: "\n").compactMap { line in
            let parts = line.components(separatedBy: "|")
            guard parts.count == 2 else { return nil }
            return (text: parts[0], isChecked: parts[1] == "true")
        }
    }
}

// MARK: - EditNoteView

struct EditNoteView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultNoteColor") private var defaultNoteColor = "#A2D2FF"

    var list: BentoList
    var note: BentoNoteModel?

    @State private var title = ""
    @State private var text = ""
    @State private var colorHex = "#A2D2FF"
    @State private var cardSize = "small"
    @State private var iconName = "doc"
    @State private var isPinned = false
    @State private var isChecklist = false
    @State private var checklistInput = ""

    let colors = [
        "#FFADAD", "#FFD6A5", "#FDFFB6", "#CAFFBF",
        "#9BF6FF", "#A0C4FF", "#BDB2FF", "#FFC6FF"
    ]
    let sizes = ["small", "medium", "large"]
    let icons = [
        "doc", "pencil", "list.bullet", "star", "heart",
        "bell", "phone", "envelope", "mappin", "cart",
        "bag", "paperplane", "gift", "gamecontroller",
        "music.note", "camera", "photo", "lightbulb",
        "checkmark.circle", "exclamationmark.triangle"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Contenu") {
                    TextField("Titre", text: $title)
                    Toggle("Transformer en Checklist", isOn: $isChecklist)
                    if isChecklist {
                        TextEditor(text: $checklistInput)
                            .frame(height: 100)
                            .overlay(
                                Group {
                                    if checklistInput.isEmpty {
                                        Text("Élément 1\nÉlément 2\n...")
                                            .foregroundColor(.gray)
                                            .padding(.top, 8)
                                            .padding(.leading, 5)
                                            .allowsHitTesting(false)
                                    }
                                }, alignment: .topLeading
                            )
                    } else {
                        TextEditor(text: $text).frame(height: 100)
                    }
                }
                Section("Apparence") {
                    Picker("Size", selection: $cardSize) {
                        ForEach(sizes, id: \.self) {
                            Text($0.capitalized).tag($0)
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(colors, id: \.self) { hex in
                                Circle()
                                    .fill(Color(hex: hex) ?? .blue)
                                    .frame(width: 30, height: 30)
                                    .overlay(
                                        Circle().stroke(
                                            Color.primary,
                                            lineWidth: colorHex == hex ? 2 : 0
                                        )
                                    )
                                    .onTapGesture { colorHex = hex }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    Text("Choose Icon")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 15) {
                            ForEach(icons, id: \.self) { icon in
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(width: 40, height: 40)
                                    .background(
                                        iconName == icon
                                            ? Color.accentColor.opacity(0.1)
                                            : Color.clear
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(
                                                Color.accentColor,
                                                lineWidth: iconName == icon ? 2 : 0
                                            )
                                    )
                                    .onTapGesture { iconName = icon }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                Section("Settings") {
                    Toggle("Pin Note", isOn: $isPinned)
                }
            }
            .navigationTitle(note == nil ? "New Note" : "Edit Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }
                        .disabled(title.isEmpty)
                }
            }
            .onAppear {
                if let note = note {
                    title       = note.title
                    text        = note.text
                    colorHex    = note.colorHex
                    cardSize    = note.cardSize
                    iconName    = note.iconName
                    isPinned    = note.isPinned
                    isChecklist = note.isChecklist
                    if note.isChecklist {
                        checklistInput = note.checklistData
                            .components(separatedBy: "\n")
                            .compactMap { $0.components(separatedBy: "|").first }
                            .joined(separator: "\n")
                    }
                } else {
                    colorHex = defaultNoteColor
                }
            }
        }
    }

    private func save() {
        let finalChecklistData = isChecklist
            ? checklistInput
                .components(separatedBy: "\n")
                .filter { !$0.isEmpty }
                .map { "\($0)|false" }
                .joined(separator: "\n")
            : ""

        if let note = note {
            print("📱 BentoNote Log: Updating note '\(note.title)'")
            note.title         = title
            note.text          = text
            note.colorHex      = colorHex
            note.cardSize      = cardSize
            note.iconName      = iconName
            note.isPinned      = isPinned
            note.isChecklist   = isChecklist
            note.checklistData = finalChecklistData
        } else {
            print("📱 BentoNote Log: Creating new note '\(title)'")
            let newNote = BentoNoteModel(
                title: title, text: text, colorHex: colorHex,
                cardSize: cardSize, iconName: iconName,
                isPinned: isPinned, isChecklist: isChecklist,
                checklistData: finalChecklistData
            )
            newNote.list = list
            modelContext.insert(newNote)
        }
    }
}

// MARK: - Color Extension

extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")
        var rgb: UInt64 = 0
        guard Scanner(string: h).scanHexInt64(&rgb) else { return nil }
        self.init(
            red:   Double((rgb & 0xFF0000) >> 16) / 255.0,
            green: Double((rgb & 0x00FF00) >> 8)  / 255.0,
            blue:  Double( rgb & 0x0000FF)         / 255.0
        )
    }
}
