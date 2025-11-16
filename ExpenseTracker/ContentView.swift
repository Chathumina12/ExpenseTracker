//
//  ContentView.swift
//  ExpenseTracker
//
//  Created by Chathumina Ruwindushan on 2025-11-15.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        ExpenseListView()
    }
}

private let itemFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .short
    formatter.timeStyle = .medium
    return formatter
}()

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
    }
}
