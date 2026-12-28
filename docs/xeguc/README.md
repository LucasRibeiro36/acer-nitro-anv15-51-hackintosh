# XeGuC na UHD A7A8: tentativa de 2026-12-28 (parada)

Objetivo: tirar a GPU Intel do 0 % fixo de uso. Com `-disablegfxfirmware` (escalonador do host) a WhateverXe não
conta ocupação da GPU, então `Device Utilization %` e o `powermetrics` ficam em 0 (WhateverXe #147, #176, #179, #269).
O XeGuC (rodgod-rr, MIT) carrega o GuC 70 com SLPC e RC6 e pede o boot sem `-disablegfxfirmware`.

Resultado: não funcionou nesta máquina. O pendrive voltou para a EFI do SSD (`efi-historico/ssd-v-2026-12-28`).

## Base
- WhateverXe do rodgod-rr, ramo `modo3-oficial` (9199da8), juntado com a WhateverXe 0.9.0 oficial (6a92835).
  Fork: https://github.com/LucasRibeiro36/WhateverXe, ramos `modo3-0.9.0` (junção, e127ecd) e `a7a8-xeguc`
  (tentativas da A7A8, 0c305af). Sem o fork: o 01 é a referência para resolver os conflitos à mão; o 02 e o 03
  aplicam com `git am` por cima.
- XeGuC 0.2.0 (release oficial, zip `b56670a6…`), escalonador 4 (o modo3 tem panic no wake, XeGuC#7).
- Os bytes do driver do Sequoia (AppleIntelTGLGraphics 16.0.32 do WhateverXe-Graphics 0.4.6) batem com os 25 pontos
  que o XeGuC confere.

## Patches (aplicar em ordem sobre modo3-oficial)
1. `01-merge-0.9.0-conflitos.diff`: só a resolução dos 4 conflitos do `git merge 0.9.0` (formato `--cc`).
   - AUX: primeiro o proxy AUX do G15, depois as capacidades de treino do eDP da 0.9.0; a escrita passa por
     `sendTGLAUXWrite` (recusa de escrita de refresh) e mantém o `g15AuxRecord`.
   - VBT: duplicata que envolve o painel vira conflito como na 0.9.0; nas outras portas, só ambígua, como no fork.
2. `02-merge-fix-adlRCSProfile.patch`: a 0.9.0 dividiu `processTGLAccelerator` em prepare/finish; a variável
   `adlRCSProfile` passa pela `TGLAcceleratorPreparation`. Sem isso a junção não compila.
3. `03-a7a8-xeguc.patch`: as duas tentativas na A7A8 (não funcionaram, ver abaixo).

Testes de host (`tools/test.py`): a junção não trouxe falha nova em relação ao fork e à 0.9.0 (as que falham
dependem do macOS ou do clang da Apple).

## O que aconteceu
1. **xeguc** (junção + XeGuC, sem `-disablegfxfirmware`): ligou sem aceleração, sem Metal na Intel nem na RTX.
   XeGuC = `Armed`, SLPC `NOT_RUNNING`, `N97NativePreflight=No`. Causa: na A7A8 (caminho "N97 native" da WhateverXe),
   `memoryAvailable()` em `adlnBootstrap` e `wrapAlderLakeNGetOSInformation` exigem `-disablegfxfirmware`. A trava
   existe no modo3-oficial e na 0.9.0. O autor do XeGuC testou numa UHD A78B, que segue outro caminho.
2. **xeguc2** (1º commit do patch 3: as duas travas aceitam o XeGuC via `g15DisplayFwGate()`): travou no boot.
   Com `-v`: `acelerador esperou o start do FB 30000 ms (TEMPO ESGOTADO)`, `G15 sched4 fim: escalonador=0
   GUC_STATUS=00000000` e parada em `[IGPU] HWCAPS … VEBox units enabled:1 VD`.
3. **xeguc3** (2º commit: na `wrapDisplay13FramebufferStart`, que a A7A8 usa, `GFMPPFM=0` e o aviso
   `g15FbStartDone`, que o fork só fazia na `wrapTGLFramebufferStart`): gravado no pendrive, mas não chegou a ser
   avaliado; o teste foi encerrado aí.

## Para retomar
- O caminho da A7A8 na WhateverXe foi escrito para o escalonador do host. Faltam, no mínimo, os passos do modo GuC
  que o fork só faz na Tiger Lake (ver `g15Arg("-wex-g15-sched4")` em `kern_xe.cpp`).
- Primeiro conferir no boot com `-v` se a linha do FB mostra `FB pronto` e `escalonador=4`.
- Só pelo pendrive, com o SSD como volta. Roteiro do Mac: `TESTE-XEGUC.md`.

## Compilar no Linux
O `tools/build.py` da WhateverXe roda com um `xcrun` falso no `PATH` que troca:
- `clang++` por `clang++ -target x86_64-apple-macos10.6` (LLVM 23);
- `ld` e `strip` pelos do cctools-port (o mesmo do SMCAcerNitro); `nm` e `dsymutil` pelos do LLVM.

O clang do Linux gera chamadas a `__cxa_atexit`, que o kernel não tem: junta-se ao link da WhateverXe um stub que
retorna 0 (kext injetado não descarrega). Conferência: a 0.9.0 oficial compilada assim tem os mesmos símbolos
importados e exportados que o binário oficial, e a mesma árvore sempre gera o mesmo binário.
