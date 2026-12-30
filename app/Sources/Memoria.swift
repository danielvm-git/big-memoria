import AppKit
import ServiceManagement
import SwiftUI

// O app não sabe nada sobre os harnesses: só chama o comando `memoria` e mostra a resposta.

struct Status: Decodable {
    struct Harness: Decodable, Identifiable {
        let nome, busca, resumo, estado, ajuda: String
        var id: String { nome }
    }
    let estado: String
    let harnesses: [Harness]
    let sessoes: Int
}

struct Hit: Decodable, Identifiable {
    let id, harness, projeto, titulo, data, trecho: String
}

struct CommandError: LocalizedError {
    let errorDescription: String?
}

enum Memoria {
    static func run(_ arguments: [String]) async throws -> Data {
        guard let script = Bundle.main.url(forResource: "memoria", withExtension: nil) else {
            throw CommandError(errorDescription: "O comando memoria não está dentro do app.")
        }
        return try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")
            process.arguments = [script.path] + arguments
            let output = Pipe()
            let errorFile = FileManager.default.temporaryDirectory
                .appendingPathComponent("memoria-\(UUID().uuidString).txt")
            FileManager.default.createFile(atPath: errorFile.path, contents: nil)
            defer { try? FileManager.default.removeItem(at: errorFile) }
            process.standardOutput = output
            process.standardError = try FileHandle(forWritingTo: errorFile)
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            // Saída 1 quer dizer "há algo para reparar", e a resposta continua válida.
            if process.terminationStatus > 1 {
                let detail = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
                throw CommandError(errorDescription: detail.isEmpty ? "O comando memoria falhou." : detail)
            }
            return data
        }.value
    }
}

@MainActor @Observable
final class Model {
    var status: Status?
    var hits: [Hit]?
    var error: String?
    var busy = false
    var checkedAt: Date?

    init() {
        Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(1800))
            }
        }
    }

    var icon: String {
        if error != nil { return "exclamationmark.triangle" }
        switch status?.estado {
        case "reparar": return "exclamationmark.triangle"
        default: return "brain"
        }
    }

    func refresh() async {
        await perform {
            self.status = try JSONDecoder().decode(Status.self, from: try await Memoria.run(["verificar", "--json"]))
            self.checkedAt = .now
        }
    }

    func repair() async {
        await perform { _ = try await Memoria.run(["reparar"]) }
        if error == nil { await refresh() }
    }

    func search(_ text: String) async {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { hits = nil; return }
        await perform {
            self.hits = try JSONDecoder().decode([Hit].self, from: try await Memoria.run(["buscar", "--json", query]))
        }
    }

    private func perform(_ work: () async throws -> Void) async {
        guard !busy else { return }
        busy = true
        error = nil
        do { try await work() } catch { self.error = error.localizedDescription }
        busy = false
    }
}

struct Panel: View {
    @Bindable var model: Model
    @State private var query = ""
    @State private var copied: String?
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            TextField("Buscar nas conversas antigas", text: $query)
                .textFieldStyle(.roundedBorder)
                .onSubmit { Task { await model.search(query) } }
                .onChange(of: query) { if query.isEmpty { model.hits = nil } }
            if let error = model.error {
                Text(error).font(.callout).foregroundStyle(.red).lineLimit(4)
            }
            if let hits = model.hits { results(hits) } else { harnesses }
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 340)
    }

    private var header: some View {
        HStack {
            Text("Memória").font(.headline)
            Spacer()
            if model.busy { ProgressView().controlSize(.small) }
            Text(summary).font(.callout).foregroundStyle(.secondary)
        }
    }

    private var summary: String {
        switch model.status?.estado {
        case "ok": "tudo certo"
        case "aprovar": "falta aprovar"
        case "reparar": "precisa de reparo"
        default: "verificando"
        }
    }

    private var harnesses: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(model.status?.harnesses ?? []) { item in
                HStack(alignment: .firstTextBaseline) {
                    Image(systemName: symbol(item.estado)).foregroundStyle(color(item.estado)).frame(width: 18)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.nome)
                        if !item.ajuda.isEmpty {
                            Text(item.ajuda).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue(item.estado == "ok" ? "certo" : item.estado)
            }
        }
    }

    @ViewBuilder private func results(_ hits: [Hit]) -> some View {
        if hits.isEmpty {
            Text("Nada encontrado. Tente outras palavras.").foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(hits) { hit in
                    Button { copy(hit) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.titulo).lineLimit(1)
                            Text(hit.trecho).font(.callout).foregroundStyle(.secondary)
                                .lineLimit(2).multilineTextAlignment(.leading)
                            Text(copied == hit.id ? "Pedido copiado, cole em qualquer agente"
                                 : "\(hit.harness) · \(hit.data) · \(hit.projeto)")
                                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Copiar um pedido para continuar esta conversa em outro agente")
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let status = model.status, let date = model.checkedAt {
                Text("\(status.sessoes.formatted()) conversas · verificado às \(date.formatted(date: .omitted, time: .shortened))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Toggle("Abrir ao iniciar o Mac", isOn: $opensAtLogin)
                .toggleStyle(.checkbox)
                .onChange(of: opensAtLogin) { _, enabled in setLogin(enabled) }
            HStack {
                Button("Verificar") { Task { await model.refresh() } }
                if model.status?.estado == "reparar" {
                    Button("Reparar") { Task { await model.repair() } }.buttonStyle(.borderedProminent)
                }
                Spacer()
                Button("Sair") { NSApp.terminate(nil) }
            }
            .disabled(model.busy)
        }
    }

    private func symbol(_ state: String) -> String {
        switch state {
        case "ok": "checkmark.circle.fill"
        case "aprovar": "hand.raised.fill"
        default: "exclamationmark.triangle.fill"
        }
    }

    private func color(_ state: String) -> Color {
        switch state {
        case "ok": .green
        case "aprovar": .orange
        default: .red
        }
    }

    private func copy(_ hit: Hit) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(
            "Use o deja para ler a conversa \(hit.id) (\(hit.titulo)) e continue a partir dela.", forType: .string)
        copied = hit.id
    }

    private func setLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        guard enabled != (service.status == .enabled) else { return }
        do {
            if enabled { try service.register() } else { try service.unregister() }
        } catch {
            model.error = "Não consegui mudar a abertura automática: \(error.localizedDescription)"
            opensAtLogin = service.status == .enabled
        }
    }
}

@main
struct MemoriaApp: App {
    @State private var model = Model()

    var body: some Scene {
        MenuBarExtra("Memória", systemImage: model.icon) { Panel(model: model) }
            .menuBarExtraStyle(.window)
    }
}
