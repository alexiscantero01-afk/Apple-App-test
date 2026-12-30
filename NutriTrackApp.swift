import SwiftUI
import SwiftData

@main
struct NutriTrackApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
            .modelContainer(for: [FoodItem.self, DailyTarget.self, WeightEntry.self, Repas.self])
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var targets: [DailyTarget]

    var body: some View {
        TabView {
            FoodLogView().tabItem { Label("Journal", systemImage: "fork.knife") }
            MesRepasView().tabItem { Label("Mes repas", systemImage: "takeoutbag.and.cup.and.straw") }
            ChatView().tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
            TrendsView().tabItem { Label("Tendances", systemImage: "chart.xyaxis.line") }
        }
        .tint(.primary)
        .task { Cle.importerAuPremierLancement() }
        .task { if targets.isEmpty { context.insert(DailyTarget()) } }
    }
}
