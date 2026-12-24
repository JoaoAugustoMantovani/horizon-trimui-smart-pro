# Compilação

Use Linux x86-64 ou Ubuntu WSL2. Rust 1.97.0 e Zig 0.14.1 são instalados no cache do usuário. O build fixa o commit do Horizon R36H e usa o Cargo.lock com `--locked`. Binários são gerados para Cortex-A53 AArch64 com glibc de destino 2.33. O fork declara Rust 1.95, mas o Wasmtime/Cranelift do lockfile exige Rust 1.97.

Em Ubuntu, instale ferramentas do host e, para converter recursos, um JDK Java 25.

```bash
sudo apt-get install build-essential curl ca-certificates git pkg-config cmake \
  binutils-aarch64-linux-gnu python3 xz-utils unzip zip libasound2-dev libudev-dev
# Opcionais para o teste QEMU
sudo apt-get install qemu-user libc6-dev-arm64-cross

bash scripts/build.sh
bash scripts/verify.sh
bash scripts/package.sh game
# Pacote independente do cliente
bash scripts/package.sh probe
```

No Windows, execute os comandos Bash a partir da raiz deste projeto no WSL. Use `HORIZON_BUILD_DIR` para trocar o cache e `CARGO_BUILD_JOBS` para limitar os trabalhos paralelos. Escolha um sistema de arquivos Linux para o cache do Cargo. O build cria `build/horizon-official` e grava o resultado em `logs/build.log`. A verificação consulta os símbolos versionados de cada ELF e, se houver QEMU com sysroot local, testa a inicialização do binário com `--help`.

As bibliotecas ALSA 1.2.4 e udev 247.3 vêm de pacotes Debian Bullseye ARM64 com versões fixadas. O firmware fornece glibc, driver PowerVR e suas bibliotecas. O ZIP usa o driver do aparelho via caminho absoluto porque o CrossMix também contém uma biblioteca EGL de GL4ES. O pacote do jogo leva a fonte correspondente do fork em um tarball adjacente. Use os patches, scripts e arquivos em `port/` deste workspace para reproduzir as adaptações.

Para os recursos, `scripts/prepare-resources.sh` compila `horizon-prepare` para a máquina de desenvolvimento e passa os caminhos locais do usuário ao conversor. O fork mantém os seus intermediários em `.local` no cache Linux. Preserve esse diretório local e exclua os recursos de qualquer pacote de distribuição.

## Referências fixadas

| Projeto | Versão examinada | Licença e dependências |
| --- | --- | --- |
| [Horizon](https://github.com/horizon-rust/horizon/tree/2dd2ce611ffd200a048304989ec4a3bf6107fdd9) | `2dd2ce6`, linha 26.4 | LGPL-3.0-or-later, com trabalho antigo MIT. Rust, wgpu, winit e recursos do usuário |
| [Horizon R36H](https://github.com/Herbeth-LKS/horizon-r36h/tree/8f3e9911e8b87f6fa4f602aeca2be8ebc0e74f83) | `8f3e991`, Java 26.3 | LGPL-3.0-or-later. wgpu 31.0.1, winit 0.30.13, gilrs 0.11.2, ALSA e udev. O binário publicado foi compilado para uma glibc mais recente |
| [Bedrock Handheld Port](https://github.com/DankMiimer/minecraft-bedrock-handheld-port/tree/f50c11923ac07188f52d1acbe09fb4e88ffdf680) | 2.2.0, `f50c119` | GPL-3.0 no repositório e licenças próprias para os componentes. O complemento Horizon de Java 26.3 mostra a apresentação no Mali H700, enquanto o launcher principal depende do Android/Bedrock |
| [Handkit](https://github.com/code-beans/handkit/tree/75d0e6825005f86356afb581b178b69d17173098) | SDK 0.4.0, `75d0e68` | MIT. SDL 3.2.10, Conan e Zig 0.14.1. Referência para framebuffer PowerVR e ABI |
| [CrossMix OS](https://github.com/cizia64/CrossMix-OS/tree/206d612fdef83972ed54a17de955125d0c0b3528) | `206d612`, série 1.3 | GPL-3.0 no repositório. Usa firmware TrimUI, BusyBox e PortMaster na distribuição |
| [PortMaster-New](https://github.com/PortsMaster/PortMaster-New/tree/094f31cd702356084e84bc07a8dba9af72bf70a7) | Catálogo `094f31c` | MIT na raiz. Runtimes e ports têm licenças próprias. Referência de empacotamento e instalação |
