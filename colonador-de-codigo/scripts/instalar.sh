#!/usr/bin/env bash
# Colonador de Código — prepara o ambiente de engenharia reversa:
# REA + Ghidra 12.2 (decompilação nativa) + JADX (Android) + JDK 25 + ferramentas auxiliares.
# Uso: bash colonador-de-codigo/scripts/instalar.sh   (idempotente; Linux x64 com apt)
set -euo pipefail

REA_VERSAO="${REA_VERSAO:-7.0.0}"
FERRAMENTAS=/opt/rea-tools
GHIDRA_DIR="$FERRAMENTAS/ghidra_12.2_PUBLIC"
GHIDRA_URL="https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.2_build/ghidra_12.2_PUBLIC_20261016.zip"
GHIDRA_SHA256="2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67"
JADX_JAR="$FERRAMENTAS/jadx-headless-mcp-0.8.0-all.jar"
JADX_URL="https://github.com/1013503897/jadx-headless-mcp/releases/download/v0.8.0/jadx-headless-mcp-0.8.0-all.jar"
JADX_SHA256="4b9a01c23845c123c217840182d2b5f2c26a7ca20dec3d08810b310fc80a2372"
JDK25=/usr/lib/jvm/java-25-openjdk-amd64

SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"
echo "==> Node: $(node -v)  (REA exige 22.23.4+, 24.22.1+ ou 26.12.1+)"

if ! command -v rea >/dev/null 2>&1 || [ "$(rea --version 2>/dev/null)" != "$REA_VERSAO" ]; then
  echo "==> Instalando rea-agents@$REA_VERSAO"
  npm install --global "rea-agents@$REA_VERSAO"
fi

echo "==> Pacotes do sistema (JDK 25, yara, binwalk, tshark, apktool, wabt, gdb, binutils)"
$SUDO apt-get update -qq
DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -qq \
  openjdk-25-jdk-headless yara binwalk tshark apktool wabt gdb binutils file gcc unzip >/dev/null

$SUDO mkdir -p "$FERRAMENTAS"
baixar() { # url destino sha256
  local tmp; tmp="$(mktemp)"
  curl -fsSL -o "$tmp" "$1"
  echo "$3  $tmp" | sha256sum -c --quiet - || { rm -f "$tmp"; echo "SHA-256 não confere: $1" >&2; exit 1; }
  chmod 644 "$tmp" && $SUDO mv "$tmp" "$2"
}

if [ ! -x "$GHIDRA_DIR/support/analyzeHeadless" ]; then
  echo "==> Baixando Ghidra 12.2 (~570 MB)"
  baixar "$GHIDRA_URL" "$FERRAMENTAS/ghidra.zip" "$GHIDRA_SHA256"
  $SUDO unzip -q -o "$FERRAMENTAS/ghidra.zip" -d "$FERRAMENTAS" && $SUDO rm -f "$FERRAMENTAS/ghidra.zip"
fi

if [ ! -f "$JADX_JAR" ]; then
  echo "==> Baixando jadx-headless-mcp 0.8.0"
  baixar "$JADX_URL" "$JADX_JAR" "$JADX_SHA256"
fi

echo "==> Configurando o REA"
rea config --set GHIDRA_INSTALL_DIR="$GHIDRA_DIR" --set REA_JADX_MCP_JAR="$JADX_JAR" --set JAVA_HOME="$JDK25" >/dev/null
JAVA_HOME="$JDK25" rea setup --client claude-code --yes >/dev/null

echo "==> Verificando"
JAVA_HOME="$JDK25" rea doctor --format json 2>/dev/null | python3 -c '
import json,sys
for p in json.load(sys.stdin)["providerInspections"]:
    print("  ", p["id"].ljust(7), "disponivel:", p["available"])'
rea mcp doctor | head -1

echo "Pronto. Reinicie o agente para carregar as ferramentas do REA."
