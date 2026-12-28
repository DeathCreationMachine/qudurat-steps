import SwiftUI

enum Skill: String, CaseIterable, Codable {
    case reading, analogy, contextual, completion, arithmetic, geometry, data, algebra
    var isVerbal: Bool { [.reading, .analogy, .contextual, .completion].contains(self) }
    func name(_ ar: Bool) -> String {
        switch self {
        case .reading: return ar ? "استيعاب المقروء" : "Reading"
        case .analogy: return ar ? "التناظر اللفظي" : "Analogy"
        case .contextual: return ar ? "الخطأ السياقي" : "Contextual error"
        case .completion: return ar ? "إكمال الجمل" : "Sentence completion"
        case .arithmetic: return ar ? "الحساب" : "Arithmetic"
        case .geometry: return ar ? "الهندسة" : "Geometry"
        case .data: return ar ? "تحليل البيانات" : "Data analysis"
        case .algebra: return ar ? "الجبر" : "Algebra"
        }
    }
    var color: Color {
        switch self {
        case .reading: return T.sky
        case .analogy: return T.coral
        case .contextual: return T.lilac
        case .completion: return T.peach
        case .arithmetic: return T.teal
        case .geometry: return T.coral
        case .data: return T.amber
        case .algebra: return T.sky
        }
    }
    var soft: Color { color.opacity(0.16) }
    var icon: String {
        switch self {
        case .reading: return "book.fill"
        case .analogy: return "link"
        case .contextual: return "text.magnifyingglass"
        case .completion: return "text.cursor"
        case .arithmetic: return "percent"
        case .geometry: return "triangle.fill"
        case .data: return "chart.bar.fill"
        case .algebra: return "function"
        }
    }
}

struct Question: Identifiable, Codable {
    let id: String
    let skill: Skill
    let difficulty: Int
    let passage: String?
    let prompt: String
    let options: [String]
    let correctIndex: Int
    let steps: [String]
    let trap: String
    let simple: String
    let teacherApproved: Bool
}

struct Mistake: Codable, Identifiable {
    var id: String { questionId }
    let questionId: String
    var timesMissed: Int
    var dueDate: Date
    var intervalDays: Int
}

struct Profile: Codable {
    var onboarded = false
    var trackScientific = true
    var targetScore = 85
    var dailyMinutes = 10
    var examDays = 42
    var diagnosticDone = false
    var estimatedScore = 0
}

@MainActor
final class AppState: ObservableObject {
    @Published var profile = Profile()
    @Published var mastery: [String: Double] = [:] // skill raw -> 0...1
    @Published var attempts: [String: Int] = [:]
    @Published var correct: [String: Int] = [:]
    @Published var mistakes: [Mistake] = []
    @Published var streak = 0
    @Published var lastStudyDay: String = ""
    @Published var freezeAvailable = true
    @Published var practiceToday = 0
    @Published var practiceDay: String = ""
    @Published var mocksUsed = 0
    @Published var reports: [String] = []
    @Published var isPro = false
    @Published var languageArabic = true
    @Published var appearance = 0 // 0 system 1 light 2 dark

    var ar: Bool { languageArabic }
    func t(_ arText: String, _ enText: String) -> String { ar ? arText : enText }

    private var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("state.json")
    }
    struct Saved: Codable {
        var profile: Profile; var mastery: [String: Double]; var attempts: [String: Int]
        var correct: [String: Int]; var mistakes: [Mistake]; var streak: Int
        var lastStudyDay: String; var freezeAvailable: Bool; var practiceToday: Int
        var practiceDay: String; var mocksUsed: Int; var reports: [String]
        var languageArabic: Bool; var appearance: Int
    }
    init() { load() }
    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let s = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        profile = s.profile; mastery = s.mastery; attempts = s.attempts; correct = s.correct
        mistakes = s.mistakes; streak = s.streak; lastStudyDay = s.lastStudyDay
        freezeAvailable = s.freezeAvailable; practiceToday = s.practiceToday
        practiceDay = s.practiceDay; mocksUsed = s.mocksUsed; reports = s.reports
        languageArabic = s.languageArabic; appearance = s.appearance
    }
    func save() {
        let s = Saved(profile: profile, mastery: mastery, attempts: attempts, correct: correct,
                      mistakes: mistakes, streak: streak, lastStudyDay: lastStudyDay,
                      freezeAvailable: freezeAvailable, practiceToday: practiceToday,
                      practiceDay: practiceDay, mocksUsed: mocksUsed, reports: reports,
                      languageArabic: languageArabic, appearance: appearance)
        if let data = try? JSONEncoder().encode(s) { try? data.write(to: fileURL, options: .atomic) }
    }
    func deleteAll() {
        profile = Profile(); mastery = [:]; attempts = [:]; correct = [:]; mistakes = []
        streak = 0; lastStudyDay = ""; practiceToday = 0; mocksUsed = 0; reports = []
        try? FileManager.default.removeItem(at: fileURL); save()
    }

    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: date)
    }
    var todayPractice: Int { practiceDay == Self.dayKey() ? practiceToday : 0 }
    var freePracticeLeft: Int { isPro ? Int.max : max(0, 10 - todayPractice) }
    var canMock: Bool { isPro || mocksUsed < 1 }

    func recordAnswer(_ q: Question, correct isCorrect: Bool, countsForFreeLimit: Bool = true) {
        let key = q.skill.rawValue
        attempts[key, default: 0] += 1
        if isCorrect { correct[key, default: 0] += 1 }
        let total = attempts[key, default: 0]
        mastery[key] = Double(correct[key, default: 0]) / Double(max(total, 1))
        if countsForFreeLimit {
            if practiceDay != Self.dayKey() { practiceDay = Self.dayKey(); practiceToday = 0 }
            practiceToday += 1
        }
        if isCorrect {
            if let idx = mistakes.firstIndex(where: { $0.questionId == q.id }) {
                mistakes[idx].intervalDays = min(mistakes[idx].intervalDays * 2, 14)
                mistakes[idx].dueDate = Calendar.current.date(byAdding: .day, value: mistakes[idx].intervalDays, to: Date()) ?? Date()
                if mistakes[idx].intervalDays >= 14 { mistakes.remove(at: idx) }
            }
        } else {
            if let idx = mistakes.firstIndex(where: { $0.questionId == q.id }) {
                mistakes[idx].timesMissed += 1
                mistakes[idx].intervalDays = 1
                mistakes[idx].dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
            } else {
                mistakes.append(Mistake(questionId: q.id, timesMissed: 1,
                                        dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date(),
                                        intervalDays: 1))
            }
        }
        touchStreak()
        save()
    }
    func touchStreak() {
        let today = Self.dayKey()
        if lastStudyDay == today { return }
        let yesterday = Self.dayKey(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        if lastStudyDay == yesterday || lastStudyDay.isEmpty {
            streak += 1
        } else if freezeAvailable {
            freezeAvailable = false
            streak += 1
        } else {
            streak = 1
        }
        lastStudyDay = today
    }
    func masteryValue(_ skill: Skill) -> Double { mastery[skill.rawValue] ?? 0 }
    var weakSkills: [Skill] { Skill.allCases.sorted { masteryValue($0) < masteryValue($1) } }
    var dueMistakes: [Mistake] { mistakes.filter { $0.dueDate <= Date() }.sorted { $0.dueDate < $1.dueDate } }
    func question(_ id: String) -> Question? { QuestionBank.all.first { $0.id == id } }
}
