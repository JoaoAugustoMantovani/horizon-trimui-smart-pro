# Horizon para TrimUI Smart Pro

Port experimental do Horizon R36H para o TrimUI Smart Pro (TG5040) com CrossMix OS. O executável usa Linux AArch64 e o driver EGL/OpenGL ES do firmware. A conversão dos recursos é feita de uma cópia do Minecraft Java Edition 26.3 que você já possui. A execução do jogo e do mundo local acontece no console.

## Instalação no CrossMix

1. Extraia o ZIP de `dist/` na raiz do microSD. Mescle as pastas `Roms/PORTS` e `Data/ports` existentes.
2. Atualize a lista de jogos no CrossMix e abra **PORTS → Horizon Diagnostico**. A tela deve mostrar vermelho, verde e azul, nessa ordem. Mexa nos dois analógicos e pressione o D-pad, A/B/X/Y, L1/L2/R1/R2, Start e Select durante o teste de entrada.
3. Consulte `Data/ports/horizon-trimui/logs/probe.log`. O resultado esperado é `EGL=0 controles=0`. Confira também os eventos de cada botão.
4. Se o ZIP inclui o jogo, abra **Horizon TrimUI**. Com a pasta de recursos vazia, o launcher encerra a prévia após 45 segundos. Depois siga a preparação abaixo e crie um mundo novo para verificar menu, carregamento, movimento, câmera e salvamento.

O ZIP de diagnóstico instala apenas a entrada **Horizon Diagnostico**. O ZIP do jogo instala as duas entradas. Use um firmware TrimUI com glibc 2.33 ou posterior. O launcher usa `/usr/lib/libEGL.so.1` ou `/usr/lib/libEGL.so` e grava os logs na pasta do port.

## Recursos do jogo

Abra Minecraft Java Edition **26.3** até o menu no seu launcher para ter os arquivos da instalação. Para conversão em Linux ou WSL, use Java 25 e o procedimento do [BUILD.md](BUILD.md). O conversor lê os recursos locais. Quando a preparação da instalação oficial pedir o JAR de servidor, passe o JAR 26.3 já obtido por você com `--server-jar`.

```bash
bash scripts/prepare-resources.sh --minecraft-dir /caminho/.minecraft /caminho/recursos
```

Use `--prism-dir` para uma instalação Prism Launcher ou instância compatível. O argumento `--java-home` seleciona o JDK. Copie o **conteúdo** da pasta de saída para `Data/ports/horizon-trimui/resources/`. Mantenha seus recursos e mundos no seu cartão. Os mundos ficam em `Data/ports/horizon-trimui/game/saves/`.

## Controles iniciais

O jogo herda a entrada evdev e o mapeamento do Horizon R36H via gilrs. No CrossMix, o launcher usa a descoberta direta de dispositivos via inotify. Os nomes em tela seguem as posições do padrão Xbox. Confirme os rótulos físicos no diagnóstico.

| Controle | Ação |
| --- | --- |
| Analógico esquerdo / direito | Movimento / câmera |
| A/B/X/Y, por posição | Sul pula/confirma, leste volta, oeste troca item da mão secundária, norte abre inventário |
| D-pad | Navegação. Para cima abre chat, para baixo solta item, para esquerda seleciona o bloco, para direita abre o menu radial |
| L1 / R1 | Slot anterior / próximo |
| L2 / R2 | Usar / atacar |
| Start / Select | Pausa / perspectiva |

Para sair, salve e feche o mundo pelo menu de pausa, depois use a opção de sair do Horizon. Configurações iniciais são copiadas no primeiro lançamento. O perfil usa 2 chunks de visão, 3 de simulação, 640 × 360 internos em painel 1280 × 720, até 30 FPS e áudio desativado. O log registra RSS, pico de RSS, swap, inicialização e erros.

## Compilação e estado

Veja [BUILD.md](BUILD.md) para reproduzir o build e [PROGRESS.md](PROGRESS.md) para as evidências. EGL, entrada física, menu CrossMix e gameplay precisam de validação no TrimUI real.
