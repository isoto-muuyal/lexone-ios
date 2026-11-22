import SwiftUI

struct FindLawyersView: View {
    @State private var messages: [String] = ["Hola, ¿qué necesitas?"]
    @State private var input: String = ""
    private let aiService: AISearchService = MockServices()

    var body: some View {
        VStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(messages.indices, id: \.self) { idx in
                        Text(messages[idx])
                            .padding(10)
                            .background(idx % 2 == 0 ? Color(.secondarySystemBackground) : Color.blue.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .frame(maxWidth: .infinity, alignment: idx % 2 == 0 ? .leading : .trailing)
                    }
                }
                .padding()
            }
            HStack {
                TextField("Describe tu caso...", text: $input)
                    .textFieldStyle(.roundedBorder)
                Button("Enviar") { Task { await send() } }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .navigationTitle("Buscar abogados (AI)")
        .task { try? await aiService.startConversation() }
    }

    @MainActor
    private func send() async {
        let text = input
        input = ""
        messages.append(text)
        do {
            let reply = try await aiService.sendMessage(text)
            messages.append(reply)
        } catch {
            messages.append("Error al contactar AI")
        }
    }
}

#Preview {
    NavigationStack { FindLawyersView() }
}
