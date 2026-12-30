import SwiftUI
import UIKit

// MARK: - Question runner (practice / diagnostic / mistakes / friend)
struct QuestionRunner: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @Environment(\.dismiss) var dismiss
    let title: String
    let questions: [Question]
    var countsForFreeLimit = true
    var onFinish: ((Int, Int) -> Void)? = nil

    @State private var index = 0
    @State private var selected: Int? = nil
    @State private var checked = false
    @State private var score = 0
    @State private var showSimple = false
    @State private var showReport = false
    @State private var finished = false

    var q: Question { questions[min(index, questions.count - 1)] }

    var body: some View {
        ZStack {
            T.bg(scheme).ignoresSafeArea()
            if finished {
                finishView
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text(title).font(.title2.bold())
                            Spacer()
                            Chip(text: "\(index + 1) / \(questions.count)")
                        }
                        ProgressView(value: Double(index), total: Double(max(questions.count, 1)))
                            .tint(T.teal)
                        Chip(text: q.skill.name(state.ar) + " · " + difficultyLabel, bg: q.skill.soft, fg: q.skill.color)
                        if let passage = q.passage {
                            Text(passage).font(.body).lineSpacing(8)
                                .padding(16).frame(maxWidth: .infinity, alignment: .leading)
                                .background(T.card(scheme), in: RoundedRectangle(cornerRadius: 20))
                        }
                        Text(q.prompt).font(.title3.bold()).lineSpacing(6)
                        ForEach(q.options.indices, id: \.self) { i in
                            optionButton(i)
                        }
                        if checked { feedback }
                        if !checked {
                            PrimaryButton(title: state.t("تحقق من الإجابة", "Check answer")) { check() }
                                .opacity(selected == nil ? 0.45 : 1)
                                .disabled(selected == nil)
                        } else {
                            PrimaryButton(title: index + 1 < questions.count ? state.t("السؤال التالي", "Next question") : state.t("عرض النتيجة", "See result")) { next() }
                        }
                        Button(state.t("الإبلاغ عن خطأ في السؤال", "Report an error")) { showReport = true }
                            .font(.footnote).foregroundStyle(T.muted(scheme))
                    }
                    .padding(20)
                }
            }
            if finished && score == questions.count && !questions.isEmpty { ConfettiView() }
        }
        .navigationBarTitleDisplayMode(.inline)
        .alert(state.t("الإبلاغ عن خطأ", "Report error"), isPresented: $showReport) {
            Button(state.t("حفظ البلاغ", "Save report")) {
                state.reports.append(q.id); state.save()
            }
            Button(state.t("إرسال بالبريد", "Send by email")) {
                let subject = "QuduratSteps question \(q.id)"
                if let url = URL(string: "mailto:squidsaifsupport@gmail.com?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                    UIApplication.shared.open(url)
                }
            }
            Button(state.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(state.t("سيُراجع البلاغ، وشكرًا لمساعدتك في تحسين الأسئلة.", "Your report will be reviewed. Thank you."))
        }
    }

    var difficultyLabel: String {
        switch q.difficulty { case 1: return state.t("سهل", "Easy"); case 2: return state.t("متوسط", "Medium"); default: return state.t("صعب", "Hard") }
    }

    func optionButton(_ i: Int) -> some View {
        let isSel = selected == i
        let isCorrect = checked && i == q.correctIndex
        let isWrong = checked && isSel && i != q.correctIndex
        return Button {
            guard !checked else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { selected = i }
            haptic(.light)
        } label: {
            HStack(spacing: 12) {
                Text(["أ", "ب", "ج", "د"][i]).font(.headline)
                    .frame(width: 34, height: 34)
                    .background(isCorrect ? T.teal : (isSel ? T.teal : T.soft), in: Circle())
                    .foregroundStyle(isSel || isCorrect ? .white : T.tealDark)
                Text(q.options[i]).font(.body.weight(isSel ? .bold : .regular))
                    .foregroundStyle(T.text(scheme))
                Spacer()
                if isCorrect { Image(systemName: "checkmark.circle.fill").foregroundStyle(T.teal) }
                if isWrong { Image(systemName: "xmark.circle.fill").foregroundStyle(T.coral) }
            }
            .padding(14)
            .background(isCorrect ? T.soft : T.card(scheme), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isWrong ? T.coral : (isSel ? T.teal : Color.gray.opacity(0.25)), lineWidth: isSel || isWrong ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(["أ", "ب", "ج", "د"][i]) \(q.options[i])")
    }

    var feedback: some View {
        let ok = selected == q.correctIndex
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Mascot(size: 52)
                Text(ok ? state.t("أحسنت! إجابة صحيحة", "Great! Correct") : state.t("ليست الإجابة الصحيحة، تعلّم منها", "Not quite — learn from it"))
                    .font(.headline).foregroundStyle(ok ? T.tealDark : T.coral)
            }
            Text(state.t("الحل خطوة بخطوة", "Step by step")).font(.subheadline.bold())
            ForEach(q.steps.indices, id: \.self) { i in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(i + 1)").font(.caption.bold()).frame(width: 24, height: 24)
                        .background(T.soft, in: Circle()).foregroundStyle(T.tealDark)
                    Text(q.steps[i]).font(.body)
                }
            }
            Text(state.t("الفخ الشائع: ", "Common trap: ") + q.trap)
                .font(.subheadline).padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(T.amber.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
            Button(state.t("اشرحها أبسط", "Explain it simpler")) {
                withAnimation(.spring()) { showSimple.toggle() }
            }
            .font(.subheadline.bold()).foregroundStyle(T.teal)
            if showSimple {
                Text(q.simple).font(.body).padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(T.soft, in: RoundedRectangle(cornerRadius: 14))
                Text(state.t("شرح مبسط مكتوب لهذا السؤال. مدرّس الذكاء الاصطناعي قادم مع الخادم.", "Written simple explanation for this question. AI tutor is coming with the backend."))
                    .font(.caption).foregroundStyle(T.muted(scheme))
            }
        }
        .padding(16)
        .background(ok ? T.soft.opacity(0.7) : T.coral.opacity(0.10), in: RoundedRectangle(cornerRadius: 20))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    func check() {
        guard let selected else { return }
        let ok = selected == q.correctIndex
        if ok { score += 1; hapticSuccess() } else { hapticError() }
        state.recordAnswer(q, correct: ok, countsForFreeLimit: countsForFreeLimit)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { checked = true; showSimple = false }
    }
    func next() {
        if index + 1 < questions.count {
            withAnimation(.spring()) { index += 1; selected = nil; checked = false; showSimple = false }
        } else {
            finished = true
            onFinish?(score, questions.count)
            if score >= questions.count * 3 / 4 { hapticSuccess() }
        }
    }
    var finishView: some View {
        VStack(spacing: 18) {
            Mascot(size: 130)
            Text(state.t("انتهت الجولة", "Session complete")).font(.largeTitle.bold())
            RingView(value: questions.isEmpty ? 0 : Double(score) / Double(questions.count),
                     label: "\(score)/\(questions.count)")
            Text(state.t("واصل، خطوة بخطوة تصل لهدفك", "Keep going, step by step")).foregroundStyle(T.muted(scheme))
            PrimaryButton(title: state.t("رجوع", "Back")) { dismiss() }
        }
        .padding(24)
    }
}

// MARK: - Onboarding
struct OnboardingView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @State private var step = 0
    var body: some View {
        ZStack {
            T.bg(scheme).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    HStack(spacing: 8) {
                        ForEach(0..<4, id: \.self) { i in
                            Capsule().fill(i <= step ? T.teal : Color.gray.opacity(0.3))
                                .frame(width: 36, height: 7)
                        }
                    }
                    if step == 0 {
                        Image("HeroStudents").resizable().scaledToFill()
                            .frame(height: 250).clipShape(RoundedRectangle(cornerRadius: 26))
                        Text(state.t("قدراتك، خطوة بخطوة", "Qudurat, step by step")).font(.largeTitle.bold())
                        Text(state.t("خطة يومية قصيرة توصلك ليوم اختبارك بثقة", "A short daily plan to your exam day"))
                            .foregroundStyle(T.muted(scheme)).multilineTextAlignment(.center)
                        Text(state.t("ما مسارك؟", "Your track?")).font(.headline)
                        HStack(spacing: 12) {
                            choice(state.t("علمي", "Scientific"), state.profile.trackScientific) { state.profile.trackScientific = true }
                            choice(state.t("نظري", "Theoretical"), !state.profile.trackScientific) { state.profile.trackScientific = false }
                        }
                    } else if step == 1 {
                        Mascot(size: 150)
                        Text(state.t("ما درجتك المستهدفة؟", "Target score?")).font(.title.bold())
                        HStack(spacing: 12) {
                            ForEach([75, 85, 95], id: \.self) { v in
                                choice("\(v)", state.profile.targetScore == v) { state.profile.targetScore = v }
                            }
                        }
                    } else if step == 2 {
                        Mascot(size: 150)
                        Text(state.t("كم دقيقة يوميًا؟", "Minutes per day?")).font(.title.bold())
                        HStack(spacing: 12) {
                            ForEach([5, 10, 20], id: \.self) { v in
                                choice("\(v)", state.profile.dailyMinutes == v) { state.profile.dailyMinutes = v }
                            }
                        }
                        Text(state.t("كم يومًا بقي على اختبارك؟", "Days until your exam?")).font(.headline)
                        Stepper(value: $state.profile.examDays, in: 1...365) {
                            Text("\(state.profile.examDays) " + state.t("يومًا", "days")).font(.title3.bold())
                        }
                        .padding(16).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 18))
                    } else {
                        Mascot(size: 150)
                        Text(state.t("جاهز للتشخيص؟", "Ready for diagnostic?")).font(.title.bold())
                        Text(state.t("24 سؤالًا قصيرًا يقيس مستواك في اللفظي والكمي، ثم نبني خطتك.", "24 short questions measure verbal and quantitative level, then we build your plan."))
                            .multilineTextAlignment(.center).foregroundStyle(T.muted(scheme))
                        Text(state.t("تطبيق تدريبي مستقل، غير تابع لهيئة تقويم التعليم والتدريب (قياس).", "Independent training app, not affiliated with ETEC (Qiyas)."))
                            .font(.footnote).foregroundStyle(T.muted(scheme)).multilineTextAlignment(.center)
                    }
                    PrimaryButton(title: step < 3 ? state.t("التالي", "Next") : state.t("ابدأ التشخيص المجاني", "Start free diagnostic")) {
                        if step < 3 { withAnimation(.spring()) { step += 1 } }
                        else { state.profile.onboarded = true; state.save() }
                    }
                    if step > 0 {
                        Button(state.t("رجوع", "Back")) { withAnimation(.spring()) { step -= 1 } }
                    }
                }
                .padding(22)
            }
        }
    }
    func choice(_ title: String, _ sel: Bool, _ action: @escaping () -> Void) -> some View {
        Button { haptic(.light); withAnimation(.spring()) { action() } } label: {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18)
                .background(sel ? T.soft : T.card(scheme), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(sel ? T.teal : Color.gray.opacity(0.25), lineWidth: sel ? 2 : 1))
                .foregroundStyle(sel ? T.tealDark : T.text(scheme))
        }.buttonStyle(.plain)
    }
}

// MARK: - Home
struct HomeView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @State private var showPaywall = false
    @State private var showStreak = false
    var body: some View {
        NavigationStack {
            ZStack {
                T.bg(scheme).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(state.t("مساء الخير", "Hello")).font(.largeTitle.bold())
                        Text(state.t("خطتك اليوم قصيرة وواضحة", "Your plan today is short and clear"))
                            .foregroundStyle(T.muted(scheme))
                        countdown
                        if !state.profile.diagnosticDone { diagnosticCard }
                        pathCard
                        mastery
                        HStack(spacing: 12) {
                            NavigationLink { FriendView() } label: {
                                Label(state.t("تحدي صديق", "Friend challenge"), systemImage: "person.2.fill")
                                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                                    .background(T.coral.opacity(0.16), in: RoundedRectangle(cornerRadius: 18))
                                    .foregroundStyle(T.coral)
                            }
                            Button { showPaywall = true } label: {
                                Label(state.t("الخطة المدفوعة", "Plus plan"), systemImage: "crown.fill")
                                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                                    .background(T.amber.opacity(0.20), in: RoundedRectangle(cornerRadius: 18))
                                    .foregroundStyle(Color(red: 0.55, green: 0.36, blue: 0.05))
                            }
                        }
                        Text(state.t("الأسئلة أصلية وتدريبية، ومراجعة المعلمين قيد الإعداد قبل الإطلاق الرسمي.", "Original training questions; teacher review is being prepared before official launch."))
                            .font(.caption).foregroundStyle(T.muted(scheme))
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showStreak) { StreakView() }
        }
    }
    var countdown: some View {
        HStack(spacing: 16) {
            Mascot(size: 92)
            VStack(alignment: .leading, spacing: 6) {
                Text(state.t("بقي على اختبارك", "Until your exam")).foregroundStyle(.white.opacity(0.85))
                Text("\(state.profile.examDays) " + state.t("يومًا", "days")).font(.largeTitle.bold()).foregroundStyle(.white)
                Text(state.t("هدفك", "Target") + " \(state.profile.targetScore)" +
                     (state.profile.estimatedScore > 0 ? " · " + state.t("تقدير مستواك", "Estimate") + " \(state.profile.estimatedScore)" : ""))
                    .foregroundStyle(.white.opacity(0.9)).font(.subheadline)
                ProgressView(value: Double(min(state.profile.estimatedScore, 100)), total: 100).tint(T.amber)
            }
            Spacer()
        }
        .padding(20)
        .background(T.tealDark, in: RoundedRectangle(cornerRadius: 26))
    }
    var diagnosticCard: some View {
        NavigationLink {
            QuestionRunner(title: state.t("التشخيص", "Diagnostic"),
                           questions: Diagnostic.questions(trackScientific: state.profile.trackScientific),
                           countsForFreeLimit: false) { score, total in
                state.profile.diagnosticDone = true
                state.profile.estimatedScore = total == 0 ? 0 : Int((Double(score) / Double(total) * 100).rounded())
                state.save()
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text(state.t("ابدأ التشخيص المجاني", "Start free diagnostic")).font(.headline)
                    Text(state.t("24 سؤالًا · نقاط ضعفك وخطتك", "24 questions · weak spots and plan"))
                        .font(.subheadline).foregroundStyle(T.muted(scheme))
                }
                Spacer()
                Image(systemName: "chevron.forward").foregroundStyle(T.teal)
            }
            .padding(18).background(T.soft, in: RoundedRectangle(cornerRadius: 22))
            .foregroundStyle(T.text(scheme))
        }
    }
    var pathCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(state.t("مسار اليوم", "Today's path")).font(.title3.bold())
                Spacer()
                Button { showStreak = true } label: {
                    Chip(text: "\(state.streak) " + state.t("يومًا", "days"), bg: T.amber.opacity(0.22), fg: Color(red: 0.55, green: 0.36, blue: 0.05))
                }
                if state.freezeAvailable {
                    Chip(text: state.t("تجميد متاح", "Freeze ready"), bg: T.sky.opacity(0.16), fg: T.sky)
                }
            }
            ForEach(Array(state.weakSkills.prefix(3).enumerated()), id: \.offset) { i, skill in
                NavigationLink {
                    PracticeGate(skill: skill)
                } label: {
                    HStack(spacing: 14) {
                        Text(i == 0 ? "▶" : "\(i + 1)").font(.headline)
                            .frame(width: 48, height: 48)
                            .background(i == 0 ? T.coral : skill.soft, in: Circle())
                            .foregroundStyle(i == 0 ? .white : skill.color)
                        VStack(alignment: .leading) {
                            Text(skill.name(state.ar)).font(.headline).foregroundStyle(T.text(scheme))
                            Text(i == 0 ? state.t("ابدأ من هنا", "Start here") : state.t("التالي في خطتك", "Next in your plan"))
                                .font(.caption).foregroundStyle(T.muted(scheme))
                        }
                        Spacer()
                        Text("\(Int(state.masteryValue(skill) * 100))%").font(.headline).foregroundStyle(skill.color)
                    }
                }
            }
            Text(state.t("أسئلة مجانية اليوم متبقية:", "Free questions left today:") + " \(state.isPro ? "∞" : "\(state.freePracticeLeft)")")
                .font(.footnote).foregroundStyle(T.muted(scheme))
        }
        .padding(18).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 24))
    }
    var mastery: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(state.t("إتقانك بالمهارة", "Mastery by skill")).font(.title3.bold())
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(Skill.allCases, id: \.self) { skill in
                    NavigationLink { PracticeGate(skill: skill) } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: skill.icon).foregroundStyle(skill.color)
                            Text(skill.name(state.ar)).font(.subheadline.bold()).foregroundStyle(T.text(scheme))
                                .multilineTextAlignment(.leading)
                            ProgressView(value: state.masteryValue(skill)).tint(skill.color)
                            Text("\(Int(state.masteryValue(skill) * 100))%").font(.headline).foregroundStyle(skill.color)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(skill.soft, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
            }
        }
    }
}

struct PracticeGate: View {
    @EnvironmentObject var state: AppState
    let skill: Skill
    @State private var showPaywall = false
    var body: some View {
        Group {
            if state.freePracticeLeft > 0 {
                QuestionRunner(title: skill.name(state.ar),
                               questions: Array(QuestionBank.all.filter { $0.skill == skill }
                                   .sorted { $0.difficulty < $1.difficulty }
                                   .prefix(state.isPro ? 20 : min(10, state.freePracticeLeft))))
            } else {
                VStack(spacing: 18) {
                    Mascot(size: 130)
                    Text(state.t("انتهت أسئلة اليوم المجانية", "Free questions done for today")).font(.title2.bold())
                    Text(state.t("المجاني: تشخيص + 10 أسئلة يوميًا + محاكاة واحدة. عد غدًا أو اشترك لأسئلة غير محدودة.", "Free: diagnostic + 10/day + 1 mock. Come back tomorrow or subscribe."))
                        .multilineTextAlignment(.center)
                    PrimaryButton(title: state.t("عرض الخطة المدفوعة", "See Plus")) { showPaywall = true }
                }
                .padding(24)
                .sheet(isPresented: $showPaywall) { PaywallView() }
            }
        }
    }
}

enum Diagnostic {
    static func questions(trackScientific: Bool) -> [Question] {
        var result: [Question] = []
        for skill in Skill.allCases {
            result += QuestionBank.all.filter { $0.skill == skill }.prefix(3)
        }
        return Array(result.prefix(24))
    }
}

// MARK: - Mock
struct MockView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @State private var started = false
    @State private var showPaywall = false
    var body: some View {
        NavigationStack {
            ZStack {
                T.bg(scheme).ignoresSafeArea()
                if started {
                    MockRunner { started = false }
                } else {
                    VStack(spacing: 18) {
                        Mascot(size: 140)
                        Text(state.t("محاكاة كاملة", "Full mock")).font(.largeTitle.bold())
                        Text(state.t("5 أقسام × 24 سؤالًا · 25 دقيقة لكل قسم · لا رجوع لقسم سابق", "5 sections × 24 · 25 min each · no going back"))
                            .multilineTextAlignment(.center).foregroundStyle(T.muted(scheme))
                        ForEach(1...5, id: \.self) { i in
                            HStack {
                                Text(state.t("القسم", "Section") + " \(i)").font(.headline)
                                Spacer()
                                Chip(text: "24 " + state.t("سؤالًا", "questions"))
                            }
                            .padding(14).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 16))
                        }
                        if state.canMock {
                            PrimaryButton(title: state.t("ابدأ المحاكاة", "Start mock")) {
                                state.mocksUsed += 1; state.save()
                                withAnimation(.spring()) { started = true }
                            }
                        } else {
                            Text(state.t("استخدمت محاكاتك المجانية.", "You used your free mock."))
                            PrimaryButton(title: state.t("عرض الخطة المدفوعة", "See Plus")) { showPaywall = true }
                        }
                    }
                    .padding(22)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }
}

struct MockRunner: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    var onDone: () -> Void
    @State private var section = 0
    @State private var index = 0
    @State private var answers: [String: Int] = [:]
    @State private var flagged: Set<String> = []
    @State private var secondsLeft = 25 * 60
    @State private var finished = false
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var sections: [[Question]] {
        // 5 sections x24, mixed verbal/quant by track weights, from bank (120 of 240)
        let verbal = QuestionBank.all.filter { $0.skill.isVerbal }
        let quant = QuestionBank.all.filter { !$0.skill.isVerbal }
        let perSectionVerbal = state.profile.trackScientific ? 13 : 18
        var result: [[Question]] = []
        for s in 0..<5 {
            let v = Array(verbal.dropFirst(s * perSectionVerbal).prefix(perSectionVerbal))
            let qn = Array(quant.dropFirst(s * (24 - perSectionVerbal)).prefix(24 - perSectionVerbal))
            result.append(v + qn)
        }
        return result
    }
    var current: [Question] { sections[min(section, 4)] }
    var q: Question { current[min(index, current.count - 1)] }

    var body: some View {
        Group {
            if finished { results } else { runner }
        }
        .onReceive(timer) { _ in
            guard !finished else { return }
            if secondsLeft > 0 { secondsLeft -= 1 }
            else { endSection() }
        }
    }
    var runner: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Chip(text: state.t("القسم", "Section") + " \(section + 1) / 5")
                    Spacer()
                    Chip(text: timeString, bg: secondsLeft < 300 ? T.coral.opacity(0.2) : T.amber.opacity(0.22),
                         fg: secondsLeft < 300 ? T.coral : Color(red: 0.55, green: 0.36, blue: 0.05))
                }
                ProgressView(value: Double(index + 1), total: 24).tint(T.amber)
                Chip(text: q.skill.name(state.ar), bg: q.skill.soft, fg: q.skill.color)
                if let passage = q.passage {
                    Text(passage).lineSpacing(7).padding(14)
                        .background(T.card(scheme), in: RoundedRectangle(cornerRadius: 18))
                }
                Text(q.prompt).font(.title3.bold()).lineSpacing(6)
                ForEach(q.options.indices, id: \.self) { i in
                    Button {
                        answers[q.id] = i; haptic(.light)
                    } label: {
                        HStack(spacing: 12) {
                            Text(["أ", "ب", "ج", "د"][i]).font(.headline)
                                .frame(width: 34, height: 34)
                                .background(answers[q.id] == i ? T.teal : T.soft, in: Circle())
                                .foregroundStyle(answers[q.id] == i ? .white : T.tealDark)
                            Text(q.options[i]).foregroundStyle(T.text(scheme))
                            Spacer()
                        }
                        .padding(14).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(answers[q.id] == i ? T.teal : Color.gray.opacity(0.25), lineWidth: answers[q.id] == i ? 2 : 1))
                    }.buttonStyle(.plain)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 8) {
                    ForEach(current.indices, id: \.self) { i in
                        Button { index = i } label: {
                            Text("\(i + 1)").font(.caption.bold())
                                .frame(width: 36, height: 36)
                                .background(bubbleColor(i), in: Circle())
                                .foregroundStyle(answers[current[i].id] != nil || i == index ? .white : T.muted(scheme))
                                .overlay(Circle().stroke(flagged.contains(current[i].id) ? T.amber : .clear, lineWidth: 3))
                        }.buttonStyle(.plain)
                    }
                }
                HStack(spacing: 12) {
                    Button {
                        if flagged.contains(q.id) { flagged.remove(q.id) } else { flagged.insert(q.id) }
                    } label: {
                        Label(state.t("علّم للمراجعة", "Flag"), systemImage: "flag.fill")
                            .padding(.vertical, 14).frame(maxWidth: .infinity)
                            .background(T.amber.opacity(0.2), in: RoundedRectangle(cornerRadius: 16))
                            .foregroundStyle(Color(red: 0.55, green: 0.36, blue: 0.05))
                    }
                    PrimaryButton(title: index + 1 < 24 ? state.t("التالي", "Next") : state.t("إنهاء القسم", "End section")) {
                        if index + 1 < 24 { index += 1 } else { endSection() }
                    }
                }
                Button(state.t("إنهاء القسم الآن", "End section now")) { endSection() }
                    .foregroundStyle(T.coral).font(.subheadline)
            }
            .padding(20)
        }
    }
    func bubbleColor(_ i: Int) -> Color {
        if i == index { return T.amber }
        if answers[current[i].id] != nil { return T.teal }
        return Color.gray.opacity(0.18)
    }
    var timeString: String { String(format: "%d:%02d", secondsLeft / 60, secondsLeft % 60) }
    func endSection() {
        haptic()
        if section < 4 {
            section += 1; index = 0; secondsLeft = 25 * 60
        } else {
            finished = true
            // record mastery + mistakes
            for question in sections.flatMap({ $0 }) {
                if let a = answers[question.id] {
                    state.recordAnswer(question, correct: a == question.correctIndex, countsForFreeLimit: false)
                }
            }
            let total = sections.flatMap { $0 }.count
            let score = sections.flatMap { $0 }.filter { answers[$0.id] == $0.correctIndex }.count
            state.profile.estimatedScore = total == 0 ? 0 : Int((Double(score) / Double(total) * 100).rounded())
            state.save()
            hapticSuccess()
        }
    }
    var results: some View {
        let all = sections.flatMap { $0 }
        let score = all.filter { answers[$0.id] == $0.correctIndex }.count
        let verbal = all.filter { $0.skill.isVerbal }
        let quant = all.filter { !$0.skill.isVerbal }
        let vScore = verbal.filter { answers[$0.id] == $0.correctIndex }.count
        let qScore = quant.filter { answers[$0.id] == $0.correctIndex }.count
        let wrong = all.filter { answers[$0.id] != nil && answers[$0.id] != $0.correctIndex }
        return ScrollView {
            VStack(spacing: 18) {
                Mascot(size: 110)
                Text(state.t("نتيجتك", "Your result")).font(.largeTitle.bold())
                RingView(value: all.isEmpty ? 0 : Double(score) / Double(all.count),
                         label: "\(all.isEmpty ? 0 : score * 100 / all.count)")
                Text(state.t("تقدير تدريبي وليس درجة رسمية", "Training estimate, not an official score"))
                    .font(.caption).foregroundStyle(T.muted(scheme))
                HStack(spacing: 12) {
                    statCard(state.t("لفظي", "Verbal"), "\(vScore)/\(verbal.count)", T.sky)
                    statCard(state.t("كمي", "Quantitative"), "\(qScore)/\(quant.count)", T.teal)
                    statCard(state.t("صحيحة", "Correct"), "\(score)", T.coral)
                }
                ShareCardButton(score: all.isEmpty ? 0 : score * 100 / all.count)
                if !wrong.isEmpty {
                    Text(state.t("راجع أخطاءك", "Review mistakes")).font(.title3.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(wrong.prefix(20)) { question in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(question.prompt).font(.subheadline.bold())
                            Text(state.t("إجابتك: ", "Yours: ") + question.options[answers[question.id] ?? 0])
                                .foregroundStyle(T.coral).font(.subheadline)
                            Text(state.t("الصحيحة: ", "Correct: ") + question.options[question.correctIndex])
                                .foregroundStyle(T.tealDark).font(.subheadline.bold())
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                PrimaryButton(title: state.t("رجوع", "Back")) { onDone() }
            }
            .padding(22)
        }
        .overlay { ConfettiView() }
    }
    func statCard(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value).font(.title3.bold()).foregroundStyle(color)
            Text(title).font(.caption).foregroundStyle(T.muted(scheme))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ShareCardButton: View {
    @EnvironmentObject var state: AppState
    let score: Int
    private var shareImage: UIImage? {
        let card = ShareCard(score: score, target: state.profile.targetScore, days: state.profile.examDays, ar: state.ar)
        let renderer = ImageRenderer(content: card.frame(width: 340, height: 420))
        renderer.scale = 3
        return renderer.uiImage
    }
    var body: some View {
        if let image = shareImage {
            ShareLink(item: Image(uiImage: image),
                      preview: SharePreview(state.t("نتيجتي", "My result"), image: Image(uiImage: image))) {
                Label(state.t("شارك بطاقة نتيجتك", "Share result card"), systemImage: "square.and.arrow.up")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(T.soft, in: RoundedRectangle(cornerRadius: 18)).foregroundStyle(T.tealDark)
            }
        }
    }
}
struct ShareCard: View {
    let score: Int; let target: Int; let days: Int; let ar: Bool
    var body: some View {
        VStack(spacing: 16) {
            Mascot(size: 120)
            Text(ar ? "نتيجتي في المحاكاة" : "My mock result").foregroundStyle(.white.opacity(0.85))
            Text("\(score)").font(.system(size: 72, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text((ar ? "هدفي" : "Target") + " \(target) · " + (ar ? "بقي" : "") + " \(days) " + (ar ? "يومًا" : "days left"))
                .foregroundStyle(.white)
            Text(ar ? "قدراتك، خطوة بخطوة" : "Qudurat, step by step").font(.headline).foregroundStyle(T.amber)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(T.tealDark)
    }
}

// MARK: - Mistakes
struct MistakesView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    var body: some View {
        NavigationStack {
            ZStack {
                T.bg(scheme).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(state.t("دفتر أخطائي", "Mistake notebook")).font(.largeTitle.bold())
                        Text(state.t("نعيدها عليك في الوقت المناسب", "We bring them back at the right time"))
                            .foregroundStyle(T.muted(scheme))
                        HStack(spacing: 10) {
                            Chip(text: "\(state.dueMistakes.count) " + state.t("مستحقة اليوم", "due today"), bg: T.coral.opacity(0.16), fg: T.coral)
                            if state.freezeAvailable {
                                Chip(text: state.t("تجميد سلسلة متاح", "Streak freeze ready"), bg: T.soft, fg: T.tealDark)
                            }
                        }
                        if state.mistakes.isEmpty {
                            VStack(spacing: 16) {
                                Mascot(size: 170)
                                Text(state.t("دفترك نظيف!", "Notebook clean!")).font(.title.bold()).foregroundStyle(T.tealDark)
                                Text(state.t("راجعت كل أخطائك. واصل التدريب لتبقى مهاراتك قوية.", "All mistakes reviewed. Keep practicing."))
                                    .multilineTextAlignment(.center).foregroundStyle(T.muted(scheme))
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 30)
                        } else {
                            ForEach(state.mistakes.sorted { $0.dueDate < $1.dueDate }) { mistake in
                                if let q = state.question(mistake.questionId) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Chip(text: q.skill.name(state.ar), bg: q.skill.soft, fg: q.skill.color)
                                            Spacer()
                                            Text(dueLabel(mistake.dueDate)).font(.caption.bold())
                                                .foregroundStyle(mistake.dueDate <= Date() ? T.coral : T.muted(scheme))
                                        }
                                        Text(q.prompt).font(.headline)
                                        Text(state.t("أخطأت", "Missed") + " \(mistake.timesMissed) " + state.t("مرات", "times"))
                                            .font(.caption).foregroundStyle(T.coral)
                                    }
                                    .padding(16).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 18))
                                }
                            }
                            NavigationLink {
                                QuestionRunner(title: state.t("مراجعة الأخطاء", "Review mistakes"),
                                               questions: (state.dueMistakes.isEmpty ? state.mistakes : state.dueMistakes)
                                                   .compactMap { state.question($0.questionId) },
                                               countsForFreeLimit: false)
                            } label: {
                                Text(state.t("راجع أخطاء اليوم", "Review today's mistakes"))
                                    .font(.headline).foregroundStyle(.white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                                    .background(T.teal, in: RoundedRectangle(cornerRadius: 18))
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
        }
    }
    func dueLabel(_ date: Date) -> String {
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
                                                   to: Calendar.current.startOfDay(for: date)).day ?? 0
        if days <= 0 { return state.t("اليوم", "Today") }
        if days == 1 { return state.t("غدًا", "Tomorrow") }
        return state.t("بعد", "In") + " \(days) " + state.t("أيام", "days")
    }
}

// MARK: - Friend challenge (local, honest)
struct FriendView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @State private var code = ""
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Mascot(size: 130)
                Text(state.t("تحدي صديق", "Friend challenge")).font(.largeTitle.bold())
                Text(state.t("10 أسئلة من أضعف مهاراتك. شارك رمزك، وكلاكما يلعب الأسئلة نفسها من الرمز.", "10 questions from your weakest skills. Share your code; both play the same set from the code."))
                    .multilineTextAlignment(.center).foregroundStyle(T.muted(scheme))
                let myCode = String(abs(state.profile.targetScore * 31 + state.streak * 7 + 1234) % 9000 + 1000)
                Chip(text: state.t("رمزك", "Your code") + ": \(myCode)", bg: T.soft, fg: T.tealDark)
                ShareLink(item: state.t("تحداني في قدراتك خطوة بخطوة، رمزي ", "Challenge me, my code ") + myCode) {
                    Label(state.t("شارك الرمز", "Share code"), systemImage: "square.and.arrow.up")
                }
                TextField(state.t("رمز صديقك", "Friend code"), text: $code)
                    .keyboardType(.numberPad).textFieldStyle(.roundedBorder)
                NavigationLink {
                    QuestionRunner(title: state.t("تحدي صديق", "Friend challenge"),
                                   questions: friendQuestions(code: code.isEmpty ? myCode : code),
                                   countsForFreeLimit: false)
                } label: {
                    Text(state.t("ابدأ التحدي", "Start challenge")).font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(T.coral, in: RoundedRectangle(cornerRadius: 18))
                }
                Text(state.t("بدون أسماء حقيقية وبدون محادثة، آمن للطلاب.", "No real names, no chat — safe for students."))
                    .font(.caption).foregroundStyle(T.muted(scheme))
            }
            .padding(22)
        }
        .background(T.bg(scheme))
    }
    func friendQuestions(code: String) -> [Question] {
        var seed = code.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        var pool = QuestionBank.all
        var result: [Question] = []
        for _ in 0..<10 {
            seed = (seed * 1103515245 + 12345) % 2147483648
            let idx = abs(seed) % pool.count
            result.append(pool.remove(at: idx))
        }
        return result
    }
}

// MARK: - Streak
struct StreakView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack {
            T.tealDark.ignoresSafeArea()
            ConfettiView()
            VStack(spacing: 20) {
                Text(state.t("سلسلة", "Streak") + " \(state.streak) " + state.t("يومًا!", "days!"))
                    .font(.largeTitle.bold()).foregroundStyle(.white)
                Mascot(size: 180)
                HStack(spacing: 10) {
                    ForEach(0..<7, id: \.self) { i in
                        Text(i < min(state.streak, 7) ? "✓" : "\(i + 1)").font(.headline)
                            .frame(width: 40, height: 40)
                            .background(i < min(state.streak, 7) ? T.amber : Color.white.opacity(0.18), in: Circle())
                            .foregroundStyle(.white)
                    }
                }
                if state.freezeAvailable {
                    Chip(text: state.t("تجميد سلسلة متاح لحمايتك", "Streak freeze protects you"), bg: .white, fg: T.tealDark)
                }
                PrimaryButton(title: state.t("أكمل مسار اليوم", "Continue today's path")) { dismiss() }
            }
            .padding(24)
        }
    }
}

// MARK: - Paywall
struct PaywallView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @Environment(\.dismiss) var dismiss
    @StateObject private var store = StoreManager()
    @State private var selected = 1
    let plans: [(String, String, String)] = [
        ("شهري", "19.99 ر.س", "مرونة كاملة، إلغاء أي وقت"),
        ("3 أشهر", "39.99 ر.س", "13.33 شهريًا · الأفضل قيمة"),
        ("سنوي", "89.99 ر.س", "7.50 شهريًا")
    ]
    var body: some View {
        ZStack {
            T.bg(scheme).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.headline)
                                .frame(width: 44, height: 44)
                                .background(T.card(scheme), in: Circle())
                                .foregroundStyle(T.muted(scheme))
                        }
                        .accessibilityLabel(state.t("إغلاق", "Close"))
                        Spacer()
                    }
                    Mascot(size: 120)
                    Text(state.t("خطتك حتى يوم اختبارك جاهزة", "Your plan to exam day is ready"))
                        .font(.title.bold()).multilineTextAlignment(.center)
                    Text(state.t("المجاني: تشخيص + 10 أسئلة يوميًا + محاكاة واحدة", "Free: diagnostic + 10/day + 1 mock"))
                        .font(.subheadline).foregroundStyle(T.muted(scheme))
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(["أسئلة غير محدودة كل يوم", "محاكاة كاملة بلا حدود", "شرح مبسط لكل سؤال", "خطة يومية ودفتر أخطاء ذكي"], id: \.self) { line in
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(T.teal)
                                Text(state.ar ? line : line)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(plans.indices, id: \.self) { i in
                        Button { withAnimation(.spring()) { selected = i }; haptic(.light) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(plans[i].0).font(.headline).foregroundStyle(T.text(scheme))
                                    Text(plans[i].2).font(.caption).foregroundStyle(T.muted(scheme))
                                }
                                Spacer()
                                Text(store.products.indices.contains(i) ? store.products[i].displayPrice : plans[i].1)
                                    .font(.headline).foregroundStyle(T.tealDark)
                            }
                            .padding(18)
                            .background(selected == i ? T.soft : T.card(scheme), in: RoundedRectangle(cornerRadius: 20))
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(selected == i ? T.teal : Color.gray.opacity(0.25), lineWidth: selected == i ? 2 : 1))
                        }.buttonStyle(.plain)
                    }
                    if store.products.isEmpty && !store.loading {
                        Text(state.t("الاشتراكات غير متاحة بعد في المتجر. كل شيء مجاني الآن ضمن الحدود المعلنة.", "Subscriptions are not yet available in the store. Free tier works as stated."))
                            .font(.footnote).foregroundStyle(T.muted(scheme)).multilineTextAlignment(.center)
                    }
                    PrimaryButton(title: state.t("اشترك الآن", "Subscribe")) {
                        if store.products.indices.contains(selected) {
                            Task { await store.purchase(store.products[selected], state: state) }
                        }
                    }
                    .opacity(store.products.isEmpty ? 0.5 : 1)
                    .disabled(store.products.isEmpty)
                    Button(state.t("استعادة المشتريات", "Restore purchases")) {
                        Task { await store.restore(state: state) }
                    }
                    .font(.headline).foregroundStyle(T.teal)
                    Text(state.t("إلغاء أي وقت · بدون تتبّع · بيانات قليلة لأن أغلب طلابنا في المدرسة", "Cancel anytime · No tracking · Minimal data"))
                        .font(.caption).foregroundStyle(T.muted(scheme)).multilineTextAlignment(.center)
                    Text("© SQUiDSAiF").font(.caption).foregroundStyle(T.muted(scheme))
                }
                .padding(22)
            }
        }
        .task { await store.load() }
    }
}

// MARK: - Settings
struct SettingsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    @State private var confirmDelete = false
    var body: some View {
        NavigationStack {
            ZStack {
                T.bg(scheme).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(state.t("الإعدادات", "Settings")).font(.largeTitle.bold())
                        HStack(spacing: 14) {
                            Mascot(size: 80)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(state.t("هدفك", "Target") + " \(state.profile.targetScore) · " + state.t("سلسلة", "Streak") + " \(state.streak)")
                                    .font(.headline)
                                Text(state.t("بقي على اختبارك", "Exam in") + " \(state.profile.examDays) " + state.t("يومًا", "days"))
                                    .foregroundStyle(T.amber)
                            }
                        }
                        .padding(18).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 22))
                        row(state.t("اللغة", "Language")) {
                            Picker("", selection: $state.languageArabic) {
                                Text("العربية").tag(true)
                                Text("English").tag(false)
                            }.pickerStyle(.segmented)
                            .onChange(of: state.languageArabic) { _, _ in state.save() }
                        }
                        row(state.t("المظهر", "Appearance")) {
                            Picker("", selection: $state.appearance) {
                                Text(state.t("تلقائي", "Auto")).tag(0)
                                Text(state.t("فاتح", "Light")).tag(1)
                                Text(state.t("داكن", "Dark")).tag(2)
                            }.pickerStyle(.segmented)
                            .onChange(of: state.appearance) { _, _ in state.save() }
                        }
                        row(state.t("التدريب دون اتصال", "Offline practice")) {
                            Text(state.t("الأسئلة محفوظة على جهازك", "Questions are on your device"))
                                .font(.subheadline).foregroundStyle(T.muted(scheme))
                        }
                        row(state.t("الخصوصية", "Privacy")) {
                            Text(state.t("لا حساب، لا تتبّع، بياناتك على جهازك فقط. الدعم: squidsaifsupport@gmail.com", "No account, no tracking, data stays on device. Support: squidsaifsupport@gmail.com"))
                                .font(.subheadline).foregroundStyle(T.muted(scheme))
                        }
                        Text(state.t("تطبيق تدريبي مستقل، غير تابع لهيئة تقويم التعليم والتدريب (قياس). © SQUiDSAiF", "Independent training app, not affiliated with ETEC (Qiyas). © SQUiDSAiF"))
                            .font(.footnote).foregroundStyle(T.muted(scheme))
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Text(state.t("حذف كل بياناتي من الجهاز", "Delete all my data"))
                                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 16)
                                .background(T.coral.opacity(0.14), in: RoundedRectangle(cornerRadius: 18))
                                .foregroundStyle(T.coral)
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
            .alert(state.t("حذف البيانات؟", "Delete data?"), isPresented: $confirmDelete) {
                Button(state.t("حذف", "Delete"), role: .destructive) { state.deleteAll() }
                Button(state.t("إلغاء", "Cancel"), role: .cancel) {}
            }
        }
    }
    func row<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 18))
    }
}
