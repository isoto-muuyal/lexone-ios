import SwiftUI

final class DashboardViewModel: ObservableObject {
    @Published var statValues: [StatCard: String] = [
        .totalTasks: "24",
        .accepted: "12",
        .earnings: "$1,250",
        .completed: "18",
        .pendingEarnings: "$300"
    ]
    @Published var searchText: String = ""
    @Published var clients: [Client] = []
    @Published var upcoming: [Appointment] = []

    private let clientsService: any ClientsService
    private let appointmentsService: any AppointmentsService
    private let taskerId: String

    init(taskerId: String = "tasker_demo") {
        self.taskerId = taskerId
        if APIConfig.accessTokenProvider() != nil {
            let real = RealServices(taskerId: taskerId)
            self.clientsService = real
            self.appointmentsService = real
        } else {
            let mock = MockServices()
            self.clientsService = mock
            self.appointmentsService = mock
        }
        Task { await load() }
    }

    @MainActor
    func load() async {
        do {
            let c = try await clientsService.fetchClients(taskerId: taskerId)
            let a = try await appointmentsService.fetchAppointments(taskerId: taskerId)
            self.clients = Array(c.prefix(5))
            self.upcoming = a.sorted { $0.date < $1.date }.prefix(5).map { $0 }
        } catch {
            // TODO: error handling
        }
    }
}

struct DashboardView: View {
    @StateObject var viewModel: DashboardViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    searchBar
                    statCards
                    clientesPreview
                    citasPreview
                }
                .padding()
            }
            .navigationTitle("Inicio")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    NavigationLink("Clientes") { ClientsListView() }
                    NavigationLink("Casos") { CasesListView() }
                    NavigationLink("Calendario") { CalendarView() }
                    NavigationLink("Find Lawyers") { FindLawyersView() }
                }
            }
        }
    }

    private var searchBar: some View {
        NavigationLink {
            FindLawyersView()
        } label: {
            HStack {
                Image(systemName: "magnifyingglass")
                Text("Search with AI")
                Spacer()
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(10)
        }
    }

    private var statCards: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 2), spacing: 12) {
            ForEach(StatCard.allCases) { card in
                NavigationLink {
                    switch card {
                    case .totalTasks, .accepted, .earnings, .completed, .pendingEarnings:
                        CasesListView()
                    }
                } label: {
                    VStack(alignment: .leading) {
                        Text(card.rawValue).font(.caption).foregroundStyle(.secondary)
                        Text(viewModel.statValues[card] ?? "-").font(.title2).bold()
                    }
                    .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
                    .padding()
                    .background(Color(.systemBackground))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.separator)))
                }
            }
        }
    }

    private var clientesPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Mis Clientes").font(.headline)
                Spacer()
                NavigationLink("Ver todos") { ClientsListView() }
            }
            ForEach(viewModel.clients) { client in
                NavigationLink(destination: ClientDetailView(client: client)) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(client.name).font(.body)
                            Text(client.email).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }

    private var citasPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Próximas citas").font(.headline)
                Spacer()
                NavigationLink("Abrir calendario") { CalendarView() }
            }
            ForEach(viewModel.upcoming) { appt in
                NavigationLink(destination: AppointmentDetailSheet(appointment: appt)) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(appt.title)
                            Text(appt.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Circle().fill(.green).frame(width: 8, height: 8)
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }
}

#Preview {
    DashboardView(viewModel: DashboardViewModel())
}
