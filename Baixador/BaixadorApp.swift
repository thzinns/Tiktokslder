import SwiftUI
import Photos

// MARK: - App

@main
struct BaixadorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

// MARK: - Modelos

struct InfoVideo: Decodable {
    let titulo: String
    let autor: String?
    let duracao: Double?
    let altura: Int?
}

struct ErroAPI: Decodable {
    let erro: String
}

enum MeuErro: LocalizedError {
    case msg(String)

    var errorDescription: String? {
        switch self {
        case .msg(let texto): return texto
        }
    }
}

enum Etapa {
    case colar, buscando, previa, baixando, salvo
}

// MARK: - Tela principal

struct ContentView: View {
    @AppStorage("servidor") private var servidor = ""
    @AppStorage("codigo") private var codigo = ""

    @State private var link = ""
    @State private var etapa: Etapa = .colar
    @State private var info: InfoVideo?
    @State private var mensagem: String?
    @State private var mostrarAjustes = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Alta qualidade, sem marca d'água.")
                        .foregroundStyle(.secondary)

                    campoLink

                    if etapa == .colar || etapa == .buscando {
                        Button {
                            Task { await buscar() }
                        } label: {
                            rotulo("Buscar vídeo", carregando: etapa == .buscando)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .disabled(etapa == .buscando)
                    }

                    if let info = info, etapa != .colar, etapa != .buscando {
                        cartao(info)
                    }

                    if let mensagem = mensagem {
                        Text(mensagem)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    }

                    Text("Para uso pessoal. Respeite os direitos de quem criou o vídeo e não republique sem dar crédito.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
                .padding()
            }
            .navigationTitle("Baixador")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        mostrarAjustes = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Ajustes")
                }
            }
            .sheet(isPresented: $mostrarAjustes) {
                Ajustes(servidor: $servidor, codigo: $codigo)
            }
            .onAppear {
                if servidor.isEmpty { mostrarAjustes = true }
            }
        }
    }

    // MARK: Partes da tela

    private var campoLink: some View {
        HStack(spacing: 8) {
            TextField("https://vm.tiktok.com/...", text: $link)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .padding(12)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))

            Button("Colar") {
                if let texto = UIPasteboard.general.string {
                    link = texto
                    Task { await buscar() }
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    private func cartao(_ info: InfoVideo) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(info.titulo)
                .font(.headline)
                .lineLimit(3)

            HStack(spacing: 8) {
                if let autor = info.autor, !autor.isEmpty {
                    Text("@" + autor.replacingOccurrences(of: "@", with: ""))
                }
                if let d = info.duracao {
                    Text(duracaoTexto(d))
                }
                if let a = info.altura {
                    Text("\(a)p")
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            switch etapa {
            case .previa:
                Button {
                    Task { await baixar() }
                } label: {
                    rotulo("Baixar e salvar em Fotos", carregando: false)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Usar outro link", action: reiniciar)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)

            case .baixando:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Baixando… pode levar um pouco.")
                        .foregroundStyle(.secondary)
                }

            case .salvo:
                Label("Salvo em Fotos, sem marca d'água.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Button {
                    reiniciar()
                } label: {
                    rotulo("Baixar outro vídeo", carregando: false)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

            default:
                EmptyView()
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    private func rotulo(_ texto: String, carregando: Bool) -> some View {
        HStack(spacing: 8) {
            if carregando { ProgressView() }
            Text(texto).fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Ações

    private func reiniciar() {
        link = ""
        info = nil
        mensagem = nil
        etapa = .colar
    }

    private func buscar() async {
        guard let alvo = extrairLink(link) else {
            mensagem = "Cole um link do TikTok para começar."
            return
        }
        link = alvo
        mensagem = nil
        etapa = .buscando

        do {
            let corpo = try JSONEncoder().encode(["url": alvo])
            let req = try requisicao("/api/info", metodo: "POST", corpo: corpo)
            let (dados, resp) = try await URLSession.shared.data(for: req)
            try checar(resp, dados)
            info = try JSONDecoder().decode(InfoVideo.self, from: dados)
            etapa = .previa
        } catch {
            mensagem = textoErro(error)
            etapa = .colar
        }
    }

    private func baixar() async {
        guard let alvo = extrairLink(link) else { return }
        mensagem = nil
        etapa = .baixando

        do {
            let codificado = alvo.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? alvo
            let req = try requisicao("/api/download?url=" + codificado)
            let (temp, resp) = try await URLSession.shared.download(for: req)

            if let h = resp as? HTTPURLResponse, !(200..<300).contains(h.statusCode) {
                let dados = (try? Data(contentsOf: temp)) ?? Data()
                try checar(resp, dados)
            }

            let destino = FileManager.default.temporaryDirectory
                .appendingPathComponent("tiktok-\(UUID().uuidString).mp4")
            try FileManager.default.moveItem(at: temp, to: destino)
            defer { try? FileManager.default.removeItem(at: destino) }

            try await salvarNaGaleria(destino)
            etapa = .salvo
        } catch {
            mensagem = textoErro(error)
            etapa = .previa
        }
    }

    // MARK: Rede

    private func requisicao(_ caminho: String, metodo: String = "GET", corpo: Data? = nil) throws -> URLRequest {
        var base = servidor.trimmingCharacters(in: .whitespacesAndNewlines)
        if base.isEmpty { throw MeuErro.msg("Defina o endereço do servidor nos Ajustes.") }
        if !base.hasPrefix("http") { base = "https://" + base }
        while base.hasSuffix("/") { base.removeLast() }

        guard let url = URL(string: base + caminho) else {
            throw MeuErro.msg("Endereço do servidor inválido. Confira nos Ajustes.")
        }
        var req = URLRequest(url: url, timeoutInterval: 180)
        req.httpMethod = metodo
        let c = codigo.trimmingCharacters(in: .whitespacesAndNewlines)
        if !c.isEmpty { req.setValue(c, forHTTPHeaderField: "X-Code") }
        if let corpo = corpo {
            req.httpBody = corpo
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return req
    }

    private func checar(_ resp: URLResponse, _ dados: Data) throws {
        guard let h = resp as? HTTPURLResponse else { return }
        if h.statusCode == 401 {
            throw MeuErro.msg("Código de acesso incorreto. Confira nos Ajustes.")
        }
        if !(200..<300).contains(h.statusCode) {
            let m = (try? JSONDecoder().decode(ErroAPI.self, from: dados))?.erro
            throw MeuErro.msg(m ?? "O servidor respondeu com erro \(h.statusCode).")
        }
    }

    private func textoErro(_ erro: Error) -> String {
        if erro is URLError {
            return "Não consegui falar com o servidor. Confira a internet e o endereço nos Ajustes. Se o servidor estava dormindo, tente de novo em 1 minuto."
        }
        return erro.localizedDescription
    }

    // MARK: Fotos

    private func salvarNaGaleria(_ arquivo: URL) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw MeuErro.msg("Sem permissão para salvar em Fotos. Libere em Ajustes do iPhone > Baixador > Fotos.")
        }
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: arquivo)
        }
    }

    // MARK: Utilidades

    // O texto compartilhado pelo TikTok costuma trazer uma frase e o link. Pegamos só o link.
    private func extrairLink(_ texto: String) -> String? {
        let tipos = NSTextCheckingResult.CheckingType.link.rawValue
        guard let detector = try? NSDataDetector(types: tipos) else { return nil }
        let intervalo = NSRange(texto.startIndex..., in: texto)
        return detector.matches(in: texto, options: [], range: intervalo)
            .compactMap { $0.url?.absoluteString }
            .first(where: { $0.contains("tiktok.com") })
    }

    private func duracaoTexto(_ segundos: Double) -> String {
        let total = Int(segundos.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Ajustes

struct Ajustes: View {
    @Binding var servidor: String
    @Binding var codigo: String
    @Environment(\.dismiss) private var fechar

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("meu-baixador.onrender.com", text: $servidor)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                } header: {
                    Text("Endereço do servidor")
                } footer: {
                    Text("É o endereço do site que você publicou no Render.")
                }

                Section {
                    SecureField("Deixe vazio se não definiu", text: $codigo)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Código de acesso")
                }
            }
            .navigationTitle("Ajustes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Concluir") { fechar() }
                        .disabled(servidor.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .interactiveDismissDisabled(servidor.trimmingCharacters(in: .whitespaces).isEmpty)
    }
}
