//
//  iosDz13App.swift
//  iosDz13
//
//  Created by Артур on 08.06.2026.
//

import SwiftUI
import CoreData

@main
struct iosDz13App: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
