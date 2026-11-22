import SwiftUI

struct ClientsListView: View {
    @State private var clients: [Client] = []
    private let service: any ClientsService = {
        if APIConfig.accessTokenProvider() != nil {
            return RealServices(taskerId: "tasker_demo")
        } else { return MockServices() }
    }()
    private let taskerId = "tasker_demo"

    var body: some View {
        List(clients) { client in
            NavigationLink(destination: ClientDetailView(client: client)) {
                VStack(alignment: .leading) {
                    Text(client.name)
                    Text(client.email).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Clientes")
        .task { await load() }
    }

    @MainActor
    private func load() async {
        do { clients = try await service.fetchClients(taskerId: taskerId) } catch { }
    }
}

struct ClientDetailView: View {
    let client: Client

    var body: some View {
        Form {
            Section("Contacto") {
                LabeledContent("Email", value: client.email)
                LabeledContent("Teléfono", value: client.phone)
                LabeledContent("Dirección", value: client.address)
            }
            if let chat = client.chat_id {
                Section("Chat") { Text(chat) }
            }
            Section("Casos") {
                ForEach(client.case_ids, id: \.self) { cid in
                    NavigationLink("Caso #\(cid)") { CasesListView(preselectCaseId: cid) }
                }
            }
        }
        .navigationTitle(client.name)
    }
}

#Preview {
    NavigationStack { ClientsListView() }
}
