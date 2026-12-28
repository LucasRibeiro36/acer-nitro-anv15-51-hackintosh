import Metal
import SwiftUI

@main
struct TesteIOSApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

/// Mede os quadros por segundo da thread principal e registra no log (linhas "TESTEIOS").
@MainActor
final class FPS: NSObject, ObservableObject {
    @Published var valor = 0
    let gpu = MTLCreateSystemDefaultDevice()?.name ?? "nenhuma"
    private var link: CADisplayLink?
    private var quadros = 0
    private var inicio = 0.0

    func iniciar() {
        guard link == nil else { return }
        link = CADisplayLink(target: self, selector: #selector(quadro))
        link?.add(to: .main, forMode: .common)
        NSLog("TESTEIOS gpu=%@", gpu)
    }

    @objc private func quadro(_ link: CADisplayLink) {
        if inicio == 0 { inicio = link.timestamp; return }
        quadros += 1
        let tempo = link.timestamp - inicio
        guard tempo >= 1 else { return }
        valor = Int((Double(quadros) / tempo).rounded())
        NSLog("TESTEIOS fps=%d", valor)
        quadros = 0
        inicio = link.timestamp
    }
}

struct ContentView: View {
    @State private var contador = 0
    @State private var girando = false
    @StateObject private var fps = FPS()

    var body: some View {
        VStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom))
                .frame(width: 80, height: 80)
                .rotationEffect(.degrees(girando ? 360 : 0))
                .animation(.linear(duration: 2).repeatForever(autoreverses: false), value: girando)
                .padding(.top, 24)
                .accessibilityHidden(true)
            Text("Contador: \(contador)").font(.title)
            Button("Somar 1") { contador += 1 }.buttonStyle(.borderedProminent)
            Text("\(fps.valor) fps · \(fps.gpu)").font(.caption).monospacedDigit()

            ScrollViewReader { proxy in
                List(0..<1000, id: \.self) { i in
                    Label("Item \(i + 1)", systemImage: "circle.fill")
                }
                .task { await rolarSozinho(proxy) }
            }
        }
        .onAppear {
            girando = true
            fps.iniciar()
        }
    }

    /// Só com o argumento -autoscroll: rola a lista sem toque, para medir a fluidez.
    private func rolarSozinho(_ proxy: ScrollViewProxy) async {
        guard CommandLine.arguments.contains("-autoscroll") else { return }
        var linha = 0
        while !Task.isCancelled {
            linha = (linha + 10) % 1000
            withAnimation(.linear(duration: 0.5)) { proxy.scrollTo(linha, anchor: .top) }
            try? await Task.sleep(for: .milliseconds(500))
        }
    }
}

#Preview {
    ContentView()
}
