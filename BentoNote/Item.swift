//
//  Item.swift
//  BentoNote
//
//  Created by Orson on 04/06/2026.
//

import Foundation
import SwiftData

@Model
final class BentoSpace {
    var id: UUID = UUID()
    var name: String = ""
    @Relationship(deleteRule: .cascade, inverse: \BentoList.space)
    var lists: [BentoList]?
    
    init(name: String) {
        self.name = name
    }
}

@Model
final class BentoList {
    var id: UUID = UUID()
    var name: String = ""
    var space: BentoSpace?
    @Relationship(deleteRule: .cascade, inverse: \BentoNoteModel.list)
    var notes: [BentoNoteModel]?
    var timestamp: Date = Date()
    
    init(name: String, timestamp: Date = Date()) {
        self.name = name
        self.timestamp = timestamp
    }
}

@Model
final class BentoNoteModel {
    var id: UUID = UUID()
    var title: String = ""
    var text: String = ""
    var colorHex: String = ""
    var cardSize: String = "" // "small", "medium", "large"
    var iconName: String = ""
    var timestamp: Date = Date()
    var isPinned: Bool = false
    var isChecklist: Bool = false
    var checklistData: String = "" // Format: "text|checked\ntext|checked"
    var list: BentoList?
    
    init(title: String, text: String = "", colorHex: String = "#FFFFFF", cardSize: String = "small", iconName: String = "doc", timestamp: Date = Date(), isPinned: Bool = false, isChecklist: Bool = false, checklistData: String = "") {
        self.title = title
        self.text = text
        self.colorHex = colorHex
        self.cardSize = cardSize
        self.iconName = iconName
        self.timestamp = timestamp
        self.isPinned = isPinned
        self.isChecklist = isChecklist
        self.checklistData = checklistData
    }
}
