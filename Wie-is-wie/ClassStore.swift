//
//  ClassStore.swift
//  Faces
//
//  Created by kristof de beer on 20/04/2026.
//

import SwiftUI
import Foundation
import Combine

class ClassStore: ObservableObject {
    @Published var classes: [ClassGroup] = []

    private let saveKey = "faces_classes"

    init() { load() }

    func addClass(name: String) {
        classes.append(ClassGroup(name: name))
        save()
    }

    func deleteClass(at offsets: IndexSet) {
        classes.remove(atOffsets: offsets)
        save()
    }

    func save() {
        if let data = try? JSONEncoder().encode(classes) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    func load() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([ClassGroup].self, from: data)
        else { return }
        classes = decoded
    }
}
