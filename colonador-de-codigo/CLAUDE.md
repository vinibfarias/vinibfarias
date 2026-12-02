# Colonador de Código — instruções para o Claude

Projeto de engenharia reversa com o REA (`rea-agents@7.0.0`). Responda em português.

- Alvos ficam em `alvos/`; conclusões e reconstruções vão para `relatorios/`;
  Evidence JSON exportadas vão para `evidencias/`.
- Use a skill `reverse-engineer-anything` e as ferramentas MCP `rea`. Se o MCP não
  estiver carregado, use a CLI `rea` (ou `npx -y rea-agents@7.0.0 ...`) com caminhos absolutos.
- Se `rea` não existir no contêiner, rode `bash colonador-de-codigo/scripts/instalar.sh`.
- Ghidra não está instalado por padrão: decompilação nativa (`decompile`, `function`,
  `trace`) exige `GHIDRA_INSTALL_DIR`. Sem ele, use as inspeções estáticas
  (`inspect-artifact`, `inspect-elf-*`, `inspect-pe-*`, `inspect-with-objdump`, `gdb`).
- Toda conclusão deve citar a evidência (evidence_id, endereço, arquivo) e as limitações.
- Só analise software que o usuário possui ou está autorizado a examinar.
