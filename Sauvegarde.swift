import Foundation
import SwiftData

struct Sauvegarde: Codable {
    struct Aliment: Codable {
        var nom: String
        var calories, proteines, lipides, glucides, magnesium, portionG: Double
        var date: Date
        var favori: Bool
    }
    struct Plat: Codable { var nom: String; var ingredients: [Ingredient] }
    struct Pesee: Codable { var date: Date; var brut: Double }

    var aliments: [Aliment]
    var repas: [Plat]
    var poids: [Pesee]
    var objectifs: [Double]   // kcal, P, L, G, mag min, cible, max

    static func fichier(_ a: [FoodItem], _ r: [Repas], _ p: [WeightEntry], _ o: DailyTarget) throws -> Data {
        let s = Sauvegarde(
            aliments: a.map { Aliment(nom: $0.nom, calories: $0.calories, proteines: $0.proteines,
                lipides: $0.lipides, glucides: $0.glucides, magnesium: $0.magnesium,
                portionG: $0.portionG, date: $0.date, favori: $0.favori) },
            repas: r.map { Plat(nom: $0.nom, ingredients: $0.ingredients) },
            poids: p.map { Pesee(date: $0.date, brut: $0.brut) },
            objectifs: [o.calories, o.proteines, o.lipides, o.glucides, o.magMin, o.magCible, o.magMax])
        return try JSONEncoder().encode(s)
    }

    /// Remplace toutes les données. Le fichier est lu en entier avant d'effacer quoi que ce soit.
    static func restaurer(_ url: URL, dans context: ModelContext, objectif o: DailyTarget) throws {
        let acces = url.startAccessingSecurityScopedResource()
        defer { if acces { url.stopAccessingSecurityScopedResource() } }
        let s = try JSONDecoder().decode(Sauvegarde.self, from: Data(contentsOf: url))

        for x in try context.fetch(FetchDescriptor<FoodItem>()) { context.delete(x) }
        for x in try context.fetch(FetchDescriptor<Repas>()) { context.delete(x) }
        for x in try context.fetch(FetchDescriptor<WeightEntry>()) { context.delete(x) }

        for a in s.aliments {
            context.insert(FoodItem(nom: a.nom, calories: a.calories, proteines: a.proteines,
                lipides: a.lipides, glucides: a.glucides, magnesium: a.magnesium,
                portionG: a.portionG, date: a.date, favori: a.favori))
        }
        for r in s.repas { context.insert(Repas(nom: r.nom, ingredients: r.ingredients)) }
        let pesees = s.poids.map { WeightEntry(date: $0.date, brut: $0.brut) }
        for p in pesees { context.insert(p) }
        WeightEntry.recalculer(pesees)
        if s.objectifs.count == 7 {
            let v = s.objectifs
            (o.calories, o.proteines, o.lipides, o.glucides) = (v[0], v[1], v[2], v[3])
            (o.magMin, o.magCible, o.magMax) = (v[4], v[5], v[6])
        }
        try context.save()
    }
}
