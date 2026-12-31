import Foundation

/// Pour 100 g. kcal, protéines, lipides, glucides : table Ciqual (ANSES), sauf Skyr, Whey protéine, Barre protéinée.
/// Magnésium et poids par unité : estimations. Ligne : emoji;nom;kcal;prot;lip;gluc;mg;unité;grammes par unité
struct Aliment: Identifiable {
    let emoji, nom, categorie, unite: String
    let kcal, p, l, g, mg, poids: Double
    var id: String { nom }

    static let categories = blocs.map(\.0)
    static let tous: [Aliment] = blocs.flatMap { categorie, texte in
        texte.split(separator: "\n").compactMap { ligne in
            let c = ligne.split(separator: ";").map(String.init)
            guard c.count == 9 else { return nil }
            let n = [2, 3, 4, 5, 6, 8].map { Double(c[$0]) ?? 0 }
            return Aliment(emoji: c[0], nom: c[1], categorie: categorie, unite: c[7],
                           kcal: n[0], p: n[1], l: n[2], g: n[3], mg: n[4], poids: n[5])
        }
    }

    private static let blocs: [(String, String)] = [
    ("Fruits", """
    🍎;Pomme;54;0.2;0.2;11.6;5;pomme;150
    🍌;Banane;87.6;1.1;0.5;19.7;27;banane;120
    🍓;Fraises;35.1;0.6;0.5;6;13;portion;150
    🫐;Myrtilles;57.7;0.9;0.3;10.6;6;portion;100
    🍊;Orange;42;0.8;0.5;8;10;orange;150
    🥝;Kiwi;60.9;0.9;0.6;11;17;kiwi;75
    🥑;Avocat;203;1.6;20.6;0;29;avocat;150
    🍇;Raisin;69.5;0.6;0.2;15.6;7;grappe;120
    🍐;Poire;56.6;0.4;0.3;12.3;7;poire;160
    🥭;Mangue;71.1;0.6;0.5;14.3;10;mangue;200
    🍍;Ananas;51.6;0.2;0.5;11.7;12;tranche;80
    🍉;Pastèque;35.4;0.7;0.5;8.3;10;tranche;250
    🍑;Pêche;37.9;0.9;0.2;7.5;9;pêche;140
    🍒;Cerises;53.7;0.8;0.3;13;11;poignée;80
    """),
    ("Légumes", """
    🍅;Tomate;17.5;0.5;0.5;3.4;11;tomate;120
    🥒;Concombre;16.8;0.7;0.1;2.9;13;portion;100
    🥕;Carotte;30.2;0.8;0.5;5.2;12;carotte;80
    🥦;Brocoli cuit;38;4.1;0.7;2.5;21;portion;150
    🥒;Courgette cuite;15.5;0.9;0.4;1.4;17;portion;150
    🥬;Épinards cuits;19.6;3.2;0.1;0.2;87;portion;150
    🫛;Haricots verts cuits;29.4;2;0.2;3;20;portion;150
    🍠;Patate douce cuite;79.1;1.7;0.1;16.3;27;pièce;150
    🥗;Salade verte;14.7;1.4;0.2;1.2;13;bol;60
    🫑;Poivron;22.6;0.8;0.3;3.5;12;poivron;150
    🍄;Champignons;21;2.1;0.4;1.8;9;portion;100
    🧅;Oignon;39;1.1;0.6;6.2;10;oignon;100
    """),
    ("Protéines", """
    🍗;Blanc de poulet cuit;141;30.1;2;0;28;filet;130
    🦃;Escalope de dinde cuite;124;28.5;1.1;0;27;escalope;120
    🥩;Bœuf haché 5 % cru;130;21.9;4.6;0.3;21;steak;125
    🍔;Bœuf haché 15 % cru;215;20.2;14.8;0.5;19;steak;125
    🥩;Steak de bœuf cuit;128;27.6;1.9;0;23;steak;130
    🍖;Jambon blanc;113;21;2.8;0.8;20;tranche;40
    🐟;Saumon cuit;199;23;11.5;0.9;30;pavé;125
    🐟;Thon au naturel;143;26.8;3.9;0;30;boîte;100
    🐟;Cabillaud cuit;106;24.5;0.9;0;32;filet;130
    🦐;Crevettes cuites;91.3;20.5;0.8;0.2;40;portion;100
    🥚;Œuf;140;12.8;9.8;0.1;12;œuf;55
    🧈;Tofu nature;147;13.4;8.5;2.9;60;portion;100
    🫘;Lentilles cuites;125;10.1;0.6;16.2;36;portion;150
    🫘;Pois chiches cuits;148;8.3;3;17.7;45;portion;150
    """),
    ("Féculents", """
    🍚;Riz blanc cuit;155;3.1;0.7;33.2;12;portion;180
    🍚;Riz complet cuit;187;3.9;1.8;37.6;43;portion;180
    🍝;Pâtes cuites;167;6.1;1.1;31.4;18;assiette;200
    🍝;Pâtes complètes cuites;173;5.7;1.2;31.8;40;assiette;200
    🍞;Pain complet;234;8.7;1.7;41.2;70;tranche;40
    🥖;Baguette;279;8.2;1;56.7;25;quart;60
    🍞;Pain de mie;290;7;5.9;48.1;22;tranche;30
    🥣;Flocons d'avoine;369;10.6;7.8;57.7;130;portion;40
    🌾;Quinoa cuit;149;4.7;1.1;27.9;64;portion;150
    🥔;Pommes de terre cuites;81;1.8;0.3;16.8;22;pièce;120
    🌾;Semoule cuite;164;5.8;0.9;31;8;portion;180
    🫓;Tortilla de blé;320;8;7.5;53;22;tortilla;60
    """),
    ("Laitiers", """
    🥛;Yaourt grec;103;3;8.2;3.7;11;pot;150
    🥛;Yaourt nature;50.1;3.8;1.7;4.3;12;pot;125
    🥣;Fromage blanc 0 %;48.4;7.3;0.1;4.2;11;pot;100
    🥣;Skyr;62;11;0.2;4;11;pot;140
    🥛;Lait demi-écrémé;47.7;3.5;1.6;5;11;verre;200
    🧀;Emmental;373;27.9;28.8;0;35;portion;30
    🧀;Mozzarella;227;16.5;17.7;0.7;20;boule;125
    🧀;Feta;284;15.1;24.3;0.5;19;portion;30
    🌰;Lait d'amande sans sucre;35.8;1.1;3.2;0.7;7;verre;200
    🌾;Boisson à l'avoine;41;0.2;1.1;7.8;7;verre;200
    🫘;Boisson au soja;42.4;3.2;2.1;1.9;20;verre;200
    """),
    ("Oléagineux et gras", """
    🥜;Beurre de cacahuète;643;22.2;51.4;17.3;170;c. à soupe;16
    🌰;Amandes;631;21.4;52.5;8.8;270;poignée;30
    🌰;Noix;709;13.3;67.3;6.9;158;poignée;30
    🌰;Noix de cajou;618;17.4;48.1;21.3;290;poignée;30
    🫒;Huile d'olive;899;0.2;99.9;0;0;c. à soupe;10
    🧈;Beurre;753;0.6;83;0.7;2;noisette;10
    🍯;Miel;331;0.7;0;82.1;2;c. à café;8
    """),
    ("Snacks et sport", """
    💪;Whey protéine;390;78;6;8;100;dose;30
    🍫;Barre protéinée;370;33;12;35;90;barre;60
    🍫;Chocolat noir 70 %;591;10.4;46.3;26.9;200;carré;10
    🍏;Compote sans sucre ajouté;64.3;0.2;0.1;15.1;5;gourde;90
    🍘;Galette de riz;381;8.4;3;77.9;130;galette;8
    🥣;Muesli;409;9.6;11.6;61.8;90;portion;50
    🍪;Biscuit sec;438;7.1;11.5;74.9;25;biscuit;8
    """),
    ("Boissons", """
    💧;Eau;0;0;0;0;0;verre;250
    ☕️;Café noir;5.8;0.2;0;1.4;3;tasse;100
    🍵;Thé sans sucre;0.4;0.1;0;0;1;tasse;200
    🧃;Jus d'orange;45.4;0.6;0.1;9.6;11;verre;200
    🥤;Soda zéro;1;0;0;0.2;0;canette;330
    🥤;Soda sucré;40.1;0;0;10;0;canette;330
    """)]
}
