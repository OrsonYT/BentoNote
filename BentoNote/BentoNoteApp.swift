//
//  BentoNoteApp.swift
//  BentoNote
//
//  Created by Orson on 04/06/2026.
//

import SwiftUI
import SwiftData

@main
struct BentoNoteApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            BentoSpace.self,
            BentoList.self,
            BentoNoteModel.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
