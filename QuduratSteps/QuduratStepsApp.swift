import SwiftUI

@main
struct QuduratStepsApp: App {
    @StateObject private var state = AppState()
    var body: some Scene {
        WindowGroup {
            Group {
                if state.profile.onboarded {
                    TabView {
                        HomeView()
                            .tabItem { Label(state.t("الرئيسية", "Home"), systemImage: "house.fill") }
                        PracticeTab()
                            .tabItem { Label(state.t("تدريب", "Practice"), systemImage: "bolt.fill") }
                        MockView()
                            .tabItem { Label(state.t("محاكاة", "Mock"), systemImage: "clock.fill") }
                        MistakesView()
                            .tabItem { Label(state.t("أخطائي", "Mistakes"), systemImage: "checkmark.circle.fill") }
                        SettingsView()
                            .tabItem { Label(state.t("الإعدادات", "Settings"), systemImage: "gearshape.fill") }
                    }
                    .tint(T.teal)
                } else {
                    OnboardingView()
                }
            }
            .environmentObject(state)
            .environment(\.layoutDirection, state.ar ? .rightToLeft : .leftToRight)
            .preferredColorScheme(state.appearance == 1 ? .light : (state.appearance == 2 ? .dark : nil))
        }
    }
}

struct PracticeTab: View {
    @EnvironmentObject var state: AppState
    @Environment(\.colorScheme) var scheme
    var body: some View {
        NavigationStack {
            ZStack {
                T.bg(scheme).ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(state.t("التدريب بالمهارة", "Practice by skill")).font(.largeTitle.bold())
                        Text(state.t("من السهل إلى الصعب، مع شرح وفخ شائع لكل سؤال", "Easy to hard, with explanation and common trap"))
                            .foregroundStyle(T.muted(scheme))
                        ForEach(Skill.allCases, id: \.self) { skill in
                            NavigationLink { PracticeGate(skill: skill) } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: skill.icon).font(.title2).foregroundStyle(skill.color)
                                        .frame(width: 52, height: 52).background(skill.soft, in: RoundedRectangle(cornerRadius: 16))
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(skill.name(state.ar)).font(.headline).foregroundStyle(T.text(scheme))
                                        Text("\(QuestionBank.all.filter { $0.skill == skill }.count) " + state.t("سؤالًا", "questions"))
                                            .font(.caption).foregroundStyle(T.muted(scheme))
                                    }
                                    Spacer()
                                    Text("\(Int(state.masteryValue(skill) * 100))%").font(.headline).foregroundStyle(skill.color)
                                }
                                .padding(16).background(T.card(scheme), in: RoundedRectangle(cornerRadius: 20))
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
        }
    }
}
