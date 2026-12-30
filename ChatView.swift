import SwiftUI
import SwiftData

struct Message: Identifiable {
    let id = UUID()
    let role: String   // "user" ou "model"
    let texte: String
}

struct ChatView: View {
    @Query private var aliments: [FoodItem]
    @Query private var repas: [Repas]
    @Query private var poids: [WeightEntry]
    @Query private var objectifs: [DailyTarget]
    @State private var messages: [Message] = []
    @State private var saisie = ""
    @State private var charge = false
    @State private var erreur: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    if messages.isEmpty {
                        Text("Demande par exemple : « Combien de protéines il me reste aujourd'hui ? »")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(messages) { m in
                        Text(LocalizedStringKey(m.texte)).textSelection(.enabled).carte()
                            .padding(m.role == "user" ? .leading : .trailing, 40)
                    }
                    if charge { ProgressView() }
                    if let erreur { Text(erreur).font(.footnote).foregroundStyle(Color.prot) }
                }.padding()
            }
            .defaultScrollAnchor(.bottom)
            .scrollDismissesKeyboard(.interactively)
            .background(Color.fond)
            .navigationTitle("Chat")
            .safeAreaInset(edge: .bottom) {
                HStack {
                    TextField("Ta question", text: $saisie, axis: .vertical).textFieldStyle(.roundedBorder)
                    Button { envoyer() } label: { Image(systemName: "arrow.up.circle.fill").font(.title) }
                        .disabled(charge || saisie.trimmingCharacters(in: .whitespaces).isEmpty)
                }.padding().background(.bar)
            }
        }
    }

    private func envoyer() {
        let question = saisie
        messages.append(Message(role: "user", texte: question))
        saisie = ""
        erreur = nil
        charge = true
        let donnees = Donnees.complet(aliments, repas, poids, objectifs.first)
        Task { @MainActor in
            do {
                let reponse = try await GeminiVisionService().discuter(messages, donnees: donnees)
                messages.append(Message(role: "model", texte: reponse))
            } catch {
                erreur = error.localizedDescription
                messages.removeLast()
                saisie = question
            }
            charge = false
        }
    }
}
