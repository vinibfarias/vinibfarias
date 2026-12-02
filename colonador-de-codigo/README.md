# Colonador de Código

Projeto de engenharia reversa baseado no **REA — Reverse Engineer Anything**
([morluto/rea](https://github.com/morluto/rea), pacote npm `rea-agents@7.0.0`, licença MIT).

A ideia: ver uma funcionalidade num app, entender **como ela funciona por dentro**
(com evidências) e reconstruir uma versão nossa.

## O que é o REA

O REA é uma CLI (`rea`) e também um **servidor MCP** com 274 ferramentas que o
Claude usa diretamente. Ele analisa, localmente e sem código-fonte:

| Tipo de alvo | Exemplos de comando | Precisa de motor nativo? |
|---|---|---|
| Apps JavaScript / Electron (pasta ou `.asar`) | `analyze-javascript-application`, `recover-javascript-sources` | Não |
| Binários ELF / PE / Mach-O (metadados) | `inspect-artifact`, `inspect-binary-hardening`, `inspect-elf-dependencies`, `inspect-pe-imports`, `inspect-go-binary`, `inspect-rust-binary` | Não |
| Binários nativos (decompilação, pseudocódigo) | `decompile`, `function`, `trace`, `xrefs`, `list-procedures` | **Sim** — Ghidra, IDA, Hopper ou Kuna |
| .NET / C# | `inspect-managed-artifact`, `inspect-managed-members` | Não |
| Android APK | `inspect-android-package`, `decode-android-resources` (apktool) | JADX para decompilar métodos |
| Sites / web | `analyze-web-bundle`, `capture-browser-scenario`, `inspect-web-network-capture` | Não (usa Playwright/Chromium) |
| Firmware | `inspect-firmware-regions`, `extract-firmware` (binwalk), `inspect-uefi-firmware` | Não |
| Tráfego de rede | `inspect-pcap-capture`, `inspect-packet-capture` (tshark) | Não |
| WASM, Python `.pyc`, SQLite, plist, etc. | `inspect-wasm-artifact`, `inspect-python-pyc`, `inspect-sqlite-database` | Não |

Cada resultado vem como **Evidence** (registro com hash SHA-256, proveniência,
limitações e "unknowns"), para que toda conclusão tenha prova.

## Como usar

**Pelo Claude (recomendado):** coloque o alvo em `alvos/` e peça, por exemplo:

> Entenda como funciona a busca do app em `alvos/MeuApp`, mostre as evidências e
> construa uma funcionalidade parecida em `relatorios/`.

O Claude usa as ferramentas MCP `rea` (configuradas em `../.mcp.json`) e a skill
`reverse-engineer-anything` (em `../.claude/skills/`).

**Pelo terminal:**

```bash
rea --help                                    # lista todos os comandos
rea analyze-javascript-application "$PWD/alvos/app" --json
rea inspect-artifact "$PWD/alvos/programa.exe"
rea doctor                                    # diagnóstico do ambiente
```

Use sempre **caminhos absolutos** para os alvos.

## Estrutura

```
colonador-de-codigo/
├── alvos/        # binários/apps a analisar (não versionado)
├── evidencias/   # Evidence JSON exportadas (não versionado)
├── relatorios/   # conclusões e reconstruções (versionado)
├── exemplos/     # alvos de treino: hello-c (C) e app-js (JavaScript)
└── scripts/instalar.sh   # reinstala tudo num ambiente novo
```

## Estado da instalação

Verificado nesta sessão:

- ✅ `rea` 7.0.0 instalado globalmente; `rea mcp doctor` saudável (274 ferramentas, 6 prompts)
- ✅ Registrado no Claude Code (MCP + skill) e no `.mcp.json` do repositório
- ✅ **Ghidra 12.2** em `/opt/rea-tools/ghidra_12.2_PUBLIC`, com **JDK 25**: decompilação nativa
  funcionando (testada no exemplo `hello-c`, onde recuperou o algoritmo da chave)
- ✅ **JADX** (`jadx-headless-mcp` 0.8.0, SHA-256 conferido) em `/opt/rea-tools/` para decompilar Android
- ✅ Ferramentas auxiliares: `objdump`, `gdb`, `yara`, `binwalk`, `tshark`, `apktool`, `wabt`
- ➖ IDA, Hopper e Kuna não instalados: são opcionais e pagos/proprietários; o Ghidra cobre o mesmo papel.

O Ghidra 12.2 exige **JDK 25** (o Java padrão do contêiner é o 21). A configuração do REA
(`~/.config/rea/rea.json`) e o `.mcp.json` já apontam para o JDK 25. No terminal, se o
`rea doctor` reclamar do Java, use `export JAVA_HOME=/usr/lib/jvm/java-25-openjdk-amd64`.

O contêiner da nuvem é temporário. O ambiente "vinibfarias" tem um script de inicialização
que reinstala tudo em cada sessão nova; se algo faltar, rode
`bash colonador-de-codigo/scripts/instalar.sh` (idempotente, confere SHA-256 dos downloads).

Exemplo de decompilação pelo terminal:

```bash
gcc -O1 -o /tmp/hello colonador-de-codigo/exemplos/hello-c/hello.c
rea decompile /tmp/hello --procedure main --provider ghidra
```

## Uso responsável

Analise apenas software que você possui ou tem autorização para examinar
(pesquisa, estudo, interoperabilidade, preservação). Ferramentas comerciais
(IDA, Hopper, JEB) exigem licença própria. Veja o
[DISCLAIMER do REA](https://github.com/morluto/rea/blob/main/DISCLAIMER.md).
