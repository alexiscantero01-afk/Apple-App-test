import SwiftUI
import SwiftData

struct FoodDetailView: View {
    let item: FoodItem
    let date: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var fermer
    @Query private var objectifs: [DailyTarget]
    @Query private var tous: [FoodItem]
    @State private var vm = DetailViewModel()

    init(item: FoodItem, date: Date) { self.item = item; self.date = date }

    private let touches = ["1", "2", "3", "/", "4", "5", "6", " ", "7", "8", "9", "⌫", ".", "0", "Log Foods", "Add"]

    var body: some View {
        let g = vm.grammes(item)
        let r = g / max(item.portionG, 1)
        let o = objectifs.first ?? DailyTarget()

        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {
                    Text(item.nom).font(.headline)
                    Macros(kcal: item.calories * r, p: item.proteines * r,
                           f: item.lipides * r, c: item.glucides * r)
                    HStack(spacing: 24) {
                        action("Favori", item.favori ? "heart.fill" : "heart") {
                            let nouveau = !item.favori
                            for a in tous where a.nom == item.nom { a.favori = nouveau }
                        }
                        action("Modifier", "checkmark") { appliquer(g); fermer() }
                        action("Supprimer", "trash") { fermer(); context.delete(item) }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Impact on Targets").font(.headline)
                        HStack {
                            Anneau(titre: "Calories", valeur: item.calories * r, objectif: o.calories, couleur: .kcal)
                            Anneau(titre: "Protéines", valeur: item.proteines * r, objectif: o.proteines, couleur: .prot)
                            Anneau(titre: "Lipides", valeur: item.lipides * r, objectif: o.lipides, couleur: .lip)
                            Anneau(titre: "Glucides", valeur: item.glucides * r, objectif: o.glucides, couleur: .gluc)
                        }
                    }.carte()
                }.padding()
            }
            clavier(g)
        }
        .background(Color.fond)
        .onAppear { vm.choisir(.g, item) }
    }

    private func appliquer(_ g: Double) {
        guard g > 0 else { return }
        let c = item.copie(grammes: g)
        item.calories = c.calories
        item.proteines = c.proteines
        item.lipides = c.lipides
        item.glucides = c.glucides
        item.magnesium = c.magnesium
        item.portionG = g
    }

    private func action(_ titre: String, _ icone: String, _ faire: @escaping () -> Void) -> some View {
        Button(action: faire) {
            VStack(spacing: 4) {
                Image(systemName: icone).frame(width: 44, height: 44)
                    .background(Color.carte, in: RoundedRectangle(cornerRadius: 12))
                Text(titre).font(.caption2)
            }
        }.buttonStyle(.plain)
    }

    private func clavier(_ g: Double) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(vm.saisie.isEmpty ? "0" : vm.saisie).font(.chiffre(22))
                Spacer()
                Text("\(vm.unite.rawValue) · \(Int(g)) g").foregroundStyle(.secondary)
            }.carte()
            HStack {
                ForEach(DetailViewModel.Unite.allCases, id: \.self) { u in
                    Button(u.rawValue) { vm.choisir(u, item) }
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(vm.unite == u ? Color.primary : Color.carte, in: Capsule())
                        .foregroundStyle(vm.unite == u ? Color.fond : Color.primary)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(touches, id: \.self) { t in
                    Button {
                        if t == "Add" || t == "Log Foods" {
                            guard g > 0 else { return }
                            context.insert(item.copie(grammes: g, date: date))
                            if t == "Log Foods" { fermer() }
                        } else { vm.taper(t) }
                    } label: {
                        Text(t == " " ? "␣" : t)
                            .font(.system(size: t.count > 2 ? 14 : 22, weight: .medium, design: .rounded))
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(t == "Add" ? Color.primary : Color.carte, in: RoundedRectangle(cornerRadius: 9))
                            .foregroundStyle(t == "Add" ? Color.fond : Color.primary)
                    }
                }
            }
        }
        .padding(8)
        .background(Color.secondary.opacity(0.18))
    }
}
