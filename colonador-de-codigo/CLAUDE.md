# Colonador de Código — instruções para o Claude

Projeto de engenharia reversa com o REA (`rea-agents@7.0.0`). Responda em português.

- Alvos ficam em `alvos/`; conclusões e reconstruções vão para `relatorios/`;
  Evidence JSON exportadas vão para `evidencias/`.
- Use a skill `reverse-engineer-anything` e as ferramentas MCP `rea`. Se o MCP não
  estiver carregado, use a CLI `rea` (ou `npx -y rea-agents@7.0.0 ...`) com caminhos absolutos.
- Se `rea` não existir no contêiner, rode `bash colonador-de-codigo/scripts/instalar.sh`.
- Motores instalados em `/opt/rea-tools/`: Ghidra 12.2 (decompilação nativa, exige JDK 25 em
  `/usr/lib/jvm/java-25-openjdk-amd64`) e jadx-headless-mcp 0.8.0 (Android). Na CLI, exporte
  `JAVA_HOME` para o JDK 25 antes de usar `--provider ghidra`.
- Toda conclusão deve citar a evidência (evidence_id, endereço, arquivo) e as limitações.
- Só analise software que o usuário possui ou está autorizado a examinar.
