import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt) {
        self.init(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
                  blue: CGFloat(hex & 255) / 255, alpha: 1)
    }
}

extension Color {
    static func duo(_ clair: UInt, _ sombre: UInt) -> Color {
        Color(UIColor { UIColor(hex: $0.userInterfaceStyle == .dark ? sombre : clair) })
    }
    static let fond = duo(0xF8F9FA, 0x0D0D0F)
    static let carte = duo(0xFFFFFF, 0x18181B)
    static let kcal = duo(0xFF8A3D, 0xFF8A3D)
    static let prot = duo(0xFF5A5F, 0xFF5A5F)
    static let lip = duo(0xFFB400, 0xFFB400)
    static let gluc = duo(0x00C48C, 0x00C48C)
}

extension Font {
    static func chiffre(_ taille: CGFloat) -> Font {
        .system(size: taille, weight: .bold, design: .rounded).monospacedDigit()
    }
}

extension View {
    func carte() -> some View {
        padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.carte, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct Macros: View {
    let kcal, p, f, c: Double
    var body: some View {
        HStack {
            colonne("Calories", kcal, .kcal)
            colonne("Protéines", p, .prot)
            colonne("Lipides", f, .lip)
            colonne("Glucides", c, .gluc)
        }
    }
    private func colonne(_ titre: String, _ v: Double, _ couleur: Color) -> some View {
        VStack(spacing: 2) {
            Text(v, format: .number.precision(.fractionLength(0...1))).font(.chiffre(24))
            Capsule().fill(couleur).frame(width: 18, height: 3)
            Text(titre).font(.caption2).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
    }
}

struct Anneau: View {
    let titre: String
    let valeur, objectif: Double
    let couleur: Color
    var body: some View {
        let ratio = objectif > 0 ? valeur / objectif : 0
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 4)
                Circle().trim(from: 0, to: min(ratio, 1))
                    .stroke(couleur, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int((ratio * 100).rounded()))%").font(.chiffre(13))
            }.frame(width: 56, height: 56)
            Text(titre).font(.caption2).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
    }
}

struct BarreCible: View {
    let titre: String
    let valeur, mini, cible, maxi: Double
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(titre)
                Spacer()
                Text("\(Int(valeur)) / \(Int(cible)) mg").monospacedDigit()
            }.font(.footnote)
            GeometryReader { g in
                let echelle = g.size.width / max(maxi, 1)
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.prot.opacity(0.15))
                    Capsule().fill(Color.prot).frame(width: min(valeur, maxi) * echelle)
                    Rectangle().frame(width: 2).offset(x: mini * echelle).opacity(0.3)
                    Rectangle().frame(width: 2).offset(x: cible * echelle)
                }
            }.frame(height: 6)
        }
    }
}
