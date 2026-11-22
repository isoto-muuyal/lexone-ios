import SwiftUI

struct CasesListView: View {
    @State private var cases: [CaseItem] = []
    private let service: any CasesService = {
        if APIConfig.accessTokenProvider() != nil {
            return RealServices(taskerId: "tasker_demo")
        } else { return MockServices() }
    }()
    private let taskerId = "tasker_demo"
    var preselectCaseId: String? = nil

    var body: some View {
        List(cases, id: \.id) { item in
            NavigationLink(destination: CaseDetailView(caseItem: item)) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(item.title).bold()
                        Text(item.clientName).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(item.status).font(.caption2)
                        .padding(6)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(Capsule())
                }
            }
        }
        .navigationTitle("Casos")
        .task { await load() }
    }

    @MainActor
    private func load() async {
        do {
            cases = try await service.fetchCases(taskerId: taskerId)
        } catch { }
    }
}

struct CaseDetailView: View {
    @State var caseItem: CaseItem
    @State private var newDescription: String = ""
    @State private var newDate: Date = Date().addingTimeInterval(86400)
    @State private var newStatus: Activity.Status = .en_progreso

    @State private var colleagues: [Colleague] = []
    @State private var selectedColleagueIds: Set<String> = []

    struct Colleague: Identifiable, Decodable {
        let id: String
        let name: String
        let email: String
    }
    struct ColleaguesResp: Decodable {
        let status_code: Int
        let colleagues: [ColleagueDTO]
    }
    struct ColleagueDTO: Decodable {
        let user_id: String
        let name: String
        let email: String
    }
    struct CaseAssignResp: Decodable {
        let status_code: Int
    }

    var body: some View {
        List {
            Section("Descripción") {
                Text(caseItem.description)
            }
            Section("Compartir con colegas") {
                if colleagues.isEmpty {
                    Text("No hay colegas de despacho")
                } else {
                    ForEach(colleagues) { c in
                        HStack {
                            Text(c.name)
                            Spacer()
                            Image(systemName: selectedColleagueIds.contains(c.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedColleagueIds.contains(c.id) ? .blue : .secondary)
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { toggle(c.id) }
                    }
                    Button("Guardar compartidos") {
                        Task { await saveShare() }
                    }
                }
            }
            Section("Actividades") {
                ForEach($caseItem.activities) { $activity in
                    HStack {
                        VStack(alignment: .leading) {
                            TextField("Descripción", text: $activity.description)
                                .textFieldStyle(.roundedBorder)
                            DatePicker("Fecha", selection: $activity.dueDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                            Picker("Estatus", selection: $activity.status) {
                                ForEach(Activity.Status.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Nueva actividad").font(.subheadline)
                    TextField("Descripción", text: $newDescription)
                        .textFieldStyle(.roundedBorder)
                    DatePicker("Fecha", selection: $newDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                    Picker("Estatus", selection: $newStatus) {
                        ForEach(Activity.Status.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Button("Agregar") { addActivity() }
                        .disabled(newDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                }
            }
        }
        .navigationTitle(caseItem.title)
        .task {
            if APIConfig.accessTokenProvider() != nil {
                do {
                    let resp: ColleaguesResp = try await APIClient.shared.getJSON("/tasker/cases/" + "tasker_demo" + "/colleagues")
                    colleagues = resp.colleagues.map { Colleague(id: $0.user_id, name: $0.name, email: $0.email) }
                    selectedColleagueIds = []
                } catch {
                    colleagues = []
                    selectedColleagueIds = []
                }
            }
        }
    }

    private func addActivity() {
        let act = Activity(id: UUID(), description: newDescription, dueDate: newDate, status: newStatus)
        caseItem.activities.append(act)
        newDescription = ""
        newDate = Date().addingTimeInterval(86400)
        newStatus = .en_progreso
    }

    private func toggle(_ id: String) {
        if selectedColleagueIds.contains(id) {
            selectedColleagueIds.remove(id)
        } else {
            selectedColleagueIds.insert(id)
        }
    }

    private func saveShare() async {
        guard APIConfig.accessTokenProvider() != nil else { return }
        // Note: The server expects repeated "assigned_tasker_ids" keys; here simplified as a single last value.
        var form: [String: String] = ["tasker_id": "tasker_demo"]
        for id in selectedColleagueIds {
            form["assigned_tasker_ids"] = id
        }
        let _: CaseAssignResp? = try? await APIClient.shared.postForm("/tasker/cases/\(caseItem.case_id)/assign", form: form)
    }
}

#Preview {
    NavigationStack { CasesListView() }
}
