# Teste do XeGuC no macOS (EFI-pendrive-xeguc2-2026-12-28)

Rodada 2. A 1ª (xeguc) ligou sem aceleração: na A7A8, a WhateverXe só liberava o driver Intel com
`-disablegfxfirmware` (N97NativePreflight=No). A xeguc2 muda só o binário da WhateverXe (ramo a7a8-xeguc, commit
4d0f0e6): as duas travas passam a aceitar o XeGuC carregado. É a primeira vez do GuC 70 na A7A8; pode dar panic no boot.

O que muda em relação à EFI semcpuname:
- WhateverXe: fork LucasRibeiro36/WhateverXe, ramo modo3-0.9.0 (rodgod-rr modo3-oficial + WhateverXe 0.9.0), compilado no Linux.
- XeGuC.kext e XeGuCFirmware.kext 0.2.0 (release oficial, sha256 do zip conferido), logo depois da WhateverXe.
- boot-args: sem `-disablegfxfirmware`, com `-wex-tgl-no-posh`.
- Escalonador 4 (padrão do XeGuC). O modo3 fica de fora: XeGuC#7 relata panic ao acordar várias vezes seguidas.
- O AppleIntelTGLCompat continua o instalado no Mac pelo WhateverXe-Graphics 0.4.6 (o código dele não mudou na 0.9.0).

## Se não ligar
Desligue, tire o pendrive e ligue pelo SSD (F12, "OpenCore"). O SSD não foi alterado.
Se travar ou der panic, anote onde parou (foto da tela, se houver texto) e mande para o Linux.

## 1. Conferir se carregou
```bash
kmutil showloaded --list-only | grep -iE 'whateverxe|xeguc|lilu|applealc'
```
```bash
ioreg -l -d1 -w0 | grep -oE '"(XeGuC|G15Guc70|G15Sched4|G15M3Vigia|G15Guc70Prio)" = [^,}]{0,60}'
```
```bash
sysctl debug.g15g70slpc_info
```
```bash
ioreg -l -w0 | grep -oE '"(N97NativePreflight|N97NativeStartAllowed|G15XeGuCSeen|G15Sched4FBGFMPPFM)" = [^,}]{0,40}'
```
Esperado: N97NativePreflight e N97NativeStartAllowed = Yes, `"XeGuC" = "Swapped70 70.49.5 ..."`, `"G15Guc70" = "External"` e SLPC `RUNNING`.

## 2. Uso da GPU (o motivo do teste)
Abra um vídeo ou o Geekbench e rode:
```bash
ioreg -r -c IOAccelerator -w0 | grep -oE '"Device Utilization %"=[0-9]+'
```
```bash
sudo powermetrics --samplers gpu_power -i 2000 -n 5 | grep -iE 'active residency|frequency|busy'
```
Esperado: utilização acima de 0 % com carga e frequência variando (antes ficava sempre no máximo).

## 3. O que pode ter quebrado
- Tela interna: imagem normal, brilho nas teclas.
- Som: alto-falantes tocando (o AppleALC usa o mesmo espaço de patches do Lilu).
- RTX: `system_profiler SPDisplaysDataType | grep -iE 'chipset|metal'` ainda mostra a RTX 3050.
- AcerNitroMenu e `sysctl -n kern.acernitro.log | tail -3`.
- Wi-Fi e Bluetooth.

## 4. Sleep
Durma 2 minutos e acorde. Repita 3 vezes, incluindo uma em que você volta a dormir da tela de login (o caso do XeGuC#7).
Depois do wake, repita o passo 1.

## 5. Mandar para o Linux
A saída dos passos 1 e 2, o que quebrou no 3, e se o sleep passou.
Se der panic: `ls -t /Library/Logs/DiagnosticReports/*.panic | head -1` e o arquivo.
