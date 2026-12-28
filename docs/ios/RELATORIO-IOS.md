# Apps de iPhone no Hackintosh: relatório (2026-12-28)

**Conclusão: dá para desenvolver apps de iPhone neste Hackintosh.** Compilação, Simulador, Preview e Run com depurador
funcionam. O Run exigiu um ajuste em cada projeto (seção 4). OpenCore, EFI, boot-args e kexts não foram alterados.

## 1. Versões e espaço
- macOS 15.8.4 (24H326), i5-13420H (4 P + 4 E, 12 threads), 16 GB de RAM.
- Xcode 26.3 (17C529), SDK do iOS 26.2, runtime iOS 26.3.1 (23D8133). É o último Xcode para o Sequoia: do 26.4 em
  diante, a Apple exige o Tahoe.
- Espaço: Xcode 4,7 GB, runtime 9,7 GB, cache do runtime 4,3 GB, `~/Library/Developer` 9,3 GB (medido durante os testes).
  O espaço livre no disco foi de 201 para 168 GiB até esse ponto.

## 2. Compilação (linha de comando, iPhone Air)
- Limpa: **14,0 s**. Depois de mudar uma linha: **2,9 s**.

## 3. O que funcionou
- **Simulador:** desenha a tela inicial e o app, sem tela preta nem aviso de GPU nas capturas.
- **Fluidez:** quase sempre 54 a 60 fps com a lista rolando e a animação. Medido por CADisplayLink na thread principal do
  app; não mede os quadros que chegam à tela.
- **Preview do SwiftUI:** desenha, anima a 60 fps e responde ao clique. O primeiro carregamento levou cerca de 2 min.
- **Run pelo Xcode:** funciona com o ajuste da seção 4, com depurador e log a 60 fps.
- **Boot do simulador:** 51 s no primeiro boot de um aparelho novo, 4 a 7 s depois.

## 4. Run: falha do depurador e solução
- **Sintoma:** `Could not attach to pid`; o app ficava com a tela branca, esperando o depurador.
- **Medido:** o `lldb` só conecta em processos assinados com `com.apple.security.get-task-allow`. Sem ela, recusa até um
  programa simples do próprio Mac. O Xcode não a coloca nos apps de Simulador.
- **Solução no projeto:** arquivo `Simulador.entitlements` com essa permissão e, na configuração Debug:
  `OTHER_CODE_SIGN_FLAGS[sdk=iphonesimulator*] = --entitlements $(SRCROOT)/Simulador.entitlements`
  Vale só para Debug no Simulador. **Precisa ser repetida em cada projeto novo.** Se o app usar outras permissões
  (App Groups, por exemplo), confira se continuam funcionando.
- **Modo de desenvolvedor:** foi ligado (`sudo DevToolsSecurity -enable`), mas sozinho não resolveu. Não testei a solução
  com ele desligado. Para desfazer: `sudo DevToolsSecurity -disable`.
- **Causa de fundo (hipótese, não testada):** os boot-args `amfi_get_out_of_my_way=0x1 amfi=0x80`, junto com a restrição
  de depuração do SIP ligada.

## 5. GPU, CPU e temperatura
- **GPU: Intel.** Todos os clientes gráficos do Simulador estavam no `IntelAccelerator` e nenhum no `NVAccel`. O contador
  de interrupções da RTX ficou parado em 25 com o app rolando. Não foi preciso forçar a RTX.
- **Uso da GPU: não medido.** O ioreg e o `powermetrics` marcam 0% mesmo com a tela animando, então não são confiáveis.
- **CPU:** cerca de 22% em uso com o app rolando.
- **Potência do processador:** 23 a 28 W (`powermetrics`, 7 amostras), com o Simulador rolando e o Preview aberto.
- **Temperatura:** 53 a 60 °C em uso; até **91 °C** nos boots do simulador.

## 6. Problemas observados
- **Primeiro uso do runtime:** mais de 3 min até abrir e até 6,3 GB de swap, enquanto o Xcode montava o cache.
- **Engasgo:** uma queda para 5 a 7 fps por cerca de 2 s, com a lista parada. Causa desconhecida; não vi outra igual.
- **iPhone Air:** `Data Migration Failed`, provavelmente porque foi reiniciado durante o primeiro boot. O app abre nele.
  Um simulador novo ("iPhone 17 Teste") iniciou sem erro.
- **Crashes do iOS simulado:** Calendário (estourou o limite de tempo sob sobrecarga) e `contactsd` (SIGSEGV), uma vez cada,
  sem efeito visto no app.

## 7. Não testado
- iPhone físico, assinatura com a conta Apple Developer, envio para a App Store e uso prolongado.

## 8. Capturas (`capturas/`)
- `00`, `01`: logotipo da Apple no primeiro boot. `02`: tela inicial do iOS.
- `03`, `04`: app parado e rolando (iPhone Air). `05`: iPhone 17 Teste.
- `06`: Run com a tela branca, antes do ajuste. `07`: Preview. `08`: app sem o depurador. `09`: Run funcionando.

## 9. Texto para o Claude Code do Linux
> Hackintosh ANV15-51, Sequoia 15.8.4: Xcode 26.3 e Simulador do iOS 26.3.1 funcionam na Intel (TGL/WhateverXe), a cerca de
> 60 fps, sem tela preta. O Preview do SwiftUI também funciona. A RTX não é usada nem necessária. Nada mudou no OpenCore, nos
> boot-args ou nos kexts. Único problema: o lldb só conecta em processos com `get-task-allow`, o que quebrava o Run do
> Xcode; foi contornado no projeto. Suspeita não testada: `amfi_get_out_of_my_way=0x1 amfi=0x80` com a restrição de
> depuração do SIP ligada. Avaliar, sem pressa e com EFI de emergência, se esses argumentos ainda são necessários para os
> kexts e drivers atuais. Outro ponto: os contadores de uso da GPU Intel marcam sempre 0%. CPU a 53-60 °C em uso e 91 °C nos boots.
