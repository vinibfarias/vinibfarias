#!/usr/bin/env bash
# Colonador de Código — prepara o ambiente de engenharia reversa (REA + ferramentas).
# Uso: bash colonador-de-codigo/scripts/instalar.sh
set -euo pipefail

REA_VERSAO="${REA_VERSAO:-7.0.0}"

echo "==> Node: $(node -v)  (REA exige 22.23.4+, 24.22.1+ ou 26.12.1+)"

if ! command -v rea >/dev/null 2>&1 || [ "$(rea --version 2>/dev/null)" != "$REA_VERSAO" ]; then
  echo "==> Instalando rea-agents@$REA_VERSAO"
  npm install --global "rea-agents@$REA_VERSAO"
fi

if command -v apt-get >/dev/null 2>&1; then
  echo "==> Instalando ferramentas auxiliares (yara, binwalk, tshark, apktool, wabt, gdb, binutils)"
  SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
  $SUDO apt-get update -qq
  DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -qq \
    yara binwalk tshark apktool wabt gdb binutils file gcc >/dev/null
fi

echo "==> Registrando o REA no Claude Code (MCP + skill)"
rea setup --client claude-code --yes >/dev/null

echo "==> Verificando servidor MCP"
rea mcp doctor | head -2

echo "Pronto. Reinicie o agente para carregar as ferramentas do REA."
