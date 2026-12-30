import Foundation
import SwiftData

@Model final class FoodItem {
    var nom: String
    var calories: Double      // valeurs pour portionG grammes
    var proteines: Double
    var lipides: Double
    var glucides: Double
    var magnesium: Double     // mg
    var portionG: Double
    var date: Date
    var favori: Bool

    init(nom: String, calories: Double, proteines: Double, lipides: Double, glucides: Double,
         magnesium: Double = 0, portionG: Double = 100, date: Date = .now, favori: Bool = false) {
        self.nom = nom
        self.calories = calories
        self.proteines = proteines
        self.lipides = lipides
        self.glucides = glucides
        self.magnesium = magnesium
        self.portionG = portionG
        self.date = date
        self.favori = favori
    }

    func copie(grammes: Double, date: Date = .now) -> FoodItem {
        let f = grammes / max(portionG, 1)
        return FoodItem(nom: nom, calories: calories * f, proteines: proteines * f,
                        lipides: lipides * f, glucides: glucides * f, magnesium: magnesium * f,
                        portionG: grammes, date: date, favori: favori)
    }
}

@Model final class DailyTarget {
    var calories: Double = 2500
    var proteines: Double = 150
    var lipides: Double = 80
    var glucides: Double = 295
    var magMin: Double = 280
    var magCible: Double = 420
    var magMax: Double = 770
    init() {}
}

@Model final class WeightEntry {
    var date: Date
    var brut: Double
    var tendance: Double

    init(date: Date = .now, brut: Double) {
        self.date = date
        self.brut = brut
        self.tendance = brut
    }

    /// Moyenne mobile exponentielle (alpha = 0,1), dans l'ordre chronologique.
    static func recalculer(_ entrees: [WeightEntry]) {
        var precedent: Double?
        for e in entrees.sorted(by: { $0.date < $1.date }) {
            e.tendance = precedent.map { $0 + 0.1 * (e.brut - $0) } ?? e.brut
            precedent = e.tendance
        }
    }
}

struct Ingredient: Codable, Hashable, Identifiable {
    var id = UUID()
    var nom: String
    var grammes, calories, proteines, lipides, glucides, magnesium: Double   // pour `grammes`
}

@Model final class Repas {
    var nom: String
    var ingredients: [Ingredient]
    init(nom: String, ingredients: [Ingredient]) {
        self.nom = nom
        self.ingredients = ingredients
    }
    var calories: Double { ingredients.reduce(0) { $0 + $1.calories } }

    func versJournal() -> FoodItem {
        func total(_ k: KeyPath<Ingredient, Double>) -> Double { ingredients.reduce(0) { $0 + $1[keyPath: k] } }
        return FoodItem(nom: nom, calories: calories, proteines: total(\.proteines), lipides: total(\.lipides),
                        glucides: total(\.glucides), magnesium: total(\.magnesium), portionG: total(\.grammes))
    }
}
