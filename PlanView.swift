import SwiftUI

struct TaskerPlan: Decodable { let status_code: Int; let plan: String; let trial_ends_at: String?; let trial_days_remaining: Int?; let storage_used_mb: Int; let storage_limit_mb: Int }

final class PlanViewModel: ObservableObject {
    @Published var current: TaskerPlan?
    @Published var isLoading = false
    @Published var error: String?

    let taskerId: String
    init(taskerId: String) { self.taskerId = taskerId }

    @MainActor
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let plan: TaskerPlan = try await APIClient.shared.getJSON("/tasker/plan/\(taskerId)")
            self.current = plan
        } catch { self.error = "No se pudo cargar el plan" }
    }

    @MainActor
    func choose(_ plan: String) async {
        struct Resp: Decodable { let status_code: Int; let plan: String }
        do {
            let resp: Resp = try await APIClient.shared.postForm("/tasker/plan/\(taskerId)", form: ["plan": plan])
            // refresh
            _ = resp
            await load()
        } catch { self.error = "No se pudo actualizar el plan" }
    }
}

struct PlanView: View {
    @StateObject var vm: PlanViewModel

    init(taskerId: String = "tasker_demo") {
        _vm = StateObject(wrappedValue: PlanViewModel(taskerId: taskerId))
    }

    var body: some View {
        List {
            if let p = vm.current {
                Section("Estado") {
                    LabeledContent("Plan", value: p.plan.uppercased())
                    if let days = p.trial_days_remaining { LabeledContent("Días de prueba restantes", value: String(days)) }
                    ProgressView(value: Double(p.storage_used_mb), total: Double(p.storage_limit_mb)) {
                        Text("Almacenamiento: \(p.storage_used_mb) / \(p.storage_limit_mb) MB")
                    }
                }
                Section("Elige tu plan") {
                    Button("BASIC") { Task { await vm.choose("basic") } }
                    Button("PRO") { Task { await vm.choose("pro") } }
                }
            } else if vm.isLoading {
                ProgressView()
            } else if let err = vm.error { Text(err).foregroundStyle(.red) }
        }
        .navigationTitle("Plan de Cuenta")
        .task { await vm.load() }
    }
}

#Preview { NavigationStack { PlanView() } }
