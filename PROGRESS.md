# Progresso

- Os seis repositórios públicos foram clonados e tiveram licença, revisão e componentes relevantes examinados. A base foi fixada no R36H 26.3 pelo código ARM64 de entrada, perfis de memória, cliente GLES e conversor. A compilação corre em um checkout Linux em WSL2.
- O port R36H usa DRM/KMS e GBM sobre Mali. O backend novo mantém a janela fullscreen/evdev e usa `eglGetDisplay(EGL_DEFAULT_DISPLAY)`, janela nativa nula e `eglSwapBuffers` no PowerVR. O Handkit documenta essa combinação em equipamento A133P da mesma família. O firmware TrimUI declara suporte a Vulkan, porém seu caminho de apresentação e compatibilidade com wgpu dependem do driver. A rodada inicial usa GLES. [Handkit](https://github.com/code-beans/handkit/blob/main/docs/platforms.md) · [Firmware TrimUI](https://github.com/trimui/firmware_smartpro/releases)
- O diagnóstico executa três trocas de buffers EGL e registra eventos do gamepad, ABI, dispositivos e memória. O launcher do jogo grava memória a cada cinco segundos e a saída do motor, com arquivos separados para jogo e diagnóstico.
- Rust 1.95 foi rejeitado pelo Cargo devido à versão mínima do Wasmtime. Rust 1.97 resolveu o erro. O wrapper Zig remove o triple no formato Rust que o cc-rs acrescentava, preservando o alvo AArch64/glibc 2.33. A compilação do hidapi precisou do cabeçalho udev do sysroot ARM64.

## Evidências

- **Ubuntu WSL2/QEMU** — diagnóstico ARM64 compilado. `readelf` identificou AArch64 e GLIBC_2.27 como símbolo versionado máximo desse executável. O QEMU executou o help e confirmou o tratamento de caminho EGL ausente.
- **Ubuntu WSL2/x86-64** — `horizon-prepare` compilou e reconheceu corretamente a ausência de recursos. O launcher do ZIP de diagnóstico encontrou o payload pelo caminho relativo ao menu e recusou a arquitetura x86-64. O ZIP e seu SHA-256 foram verificados.
- **Cliente ARM64** — `horizon-official` compilou em perfil otimizado. `readelf` confirmou AArch64 e GLIBC_2.33 como símbolo versionado máximo. No QEMU, `--help` abriu e o modo offscreen informou corretamente que a pasta de recursos estava vazia. A rota de janela framebuffer retornou o erro de driver esperado quando testada com um caminho EGL ausente. O teste reservou 144 MiB de espaço virtual de pilha para a exigência do runtime de convidados do Horizon.
- **Distribuição** — `dist/` contém os ZIPs CrossMix do cliente e do diagnóstico, o código-fonte correspondente e as somas SHA-256. Os dois lançadores são instalados em `Roms/PORTS` e os dados do port em `Data/ports/horizon-trimui`.
- **TrimUI Smart Pro** — sem acesso físico ou remoto nesta rodada. Lançamento, imagem no painel, controles físicos e abertura de mundo aguardam teste, com a cópia 26.3 do usuário para gameplay.
