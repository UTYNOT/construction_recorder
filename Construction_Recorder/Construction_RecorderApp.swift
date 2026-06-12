//
//  Construction_RecorderApp.swift
//  Construction_Recorder
//
//  Created by Tony Tu on 12/06/2026.
//

import SwiftUI
import SwiftData

@main
struct Construction_RecorderApp: App {
    var sharedModelContainer: ModelContainer = {
        do {
            return try ModelContainerFactory.makeModelContainer(inMemory: ProcessInfo.processInfo.isRunningTests)
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            AppRootView()
        }
        .modelContainer(sharedModelContainer)
    }
}

private extension ProcessInfo {
    var isRunningTests: Bool {
        environment["XCTestConfigurationFilePath"] != nil
    }
}
