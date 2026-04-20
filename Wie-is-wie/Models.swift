import SwiftUI
import Foundation

class ClassGroup: Identifiable, Codable {
    var id: UUID
    var name: String
    var createdAt: Date
    var students: [Student]

    enum CodingKeys: String, CodingKey {
        case id, name, createdAt, students
    }

    init(name: String) {
        self.id = UUID()
        self.name = name
        self.createdAt = Date()
        self.students = []
    }

    required init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        students = try c.decode([Student].self, forKey: .students)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(students, forKey: .students)
    }
}

class Student: Identifiable, Codable {
    var id: UUID
    var name: String
    var faceImageData: Data?
    var correctStreak: Int
    var nextReviewInterval: Int
    var roundsSinceLastSeen: Int
    var isLearned: Bool

    init(name: String, faceImageData: Data? = nil) {
        self.id = UUID()
        self.name = name
        self.faceImageData = faceImageData
        self.correctStreak = 0
        self.nextReviewInterval = 1
        self.roundsSinceLastSeen = 0
        self.isLearned = false
    }

    var faceImage: UIImage? {
        guard let data = faceImageData else { return nil }
        return UIImage(data: data)
    }

    func recordAnswer(correct: Bool) {
        if correct {
            correctStreak += 1
            if correctStreak >= 3 { isLearned = true }
            else { nextReviewInterval = correctStreak == 1 ? 5 : 10 }
        } else {
            correctStreak = 0
            nextReviewInterval = 2
            isLearned = false
        }
        roundsSinceLastSeen = 0
    }
}
