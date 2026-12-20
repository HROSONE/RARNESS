#!/usr/bin/env bash
# Instala o Ollama e o modelo open source de código recomendado para PCs com 8 GB de RAM.
# Uso: bash scripts/install_local_model.sh [--light]
#   --light  usa qwen2.5-coder:3b (~1,9 GB) em vez do 7B, para máquinas com pouca RAM livre.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_MODEL="qwen2.5-coder:7b"
if [[ "${1:-}" == "--light" ]]; then
  BASE_MODEL="qwen2.5-coder:3b"
fi

if ! command -v ollama >/dev/null 2>&1; then
  echo ">> Ollama não encontrado. Instalando (https://ollama.com)..."
  if [[ "$(uname -s)" == "Darwin" ]]; then
    if command -v brew >/dev/null 2>&1; then
      brew install ollama
    else
      echo "Instale o Ollama em https://ollama.com/download e rode este script de novo." >&2
      exit 1
    fi
  else
    curl -fsSL https://ollama.com/install.sh | sh
  fi
fi

if ! curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1; then
  echo ">> Iniciando o servidor Ollama em segundo plano..."
  (ollama serve >/dev/null 2>&1 &)
  for _ in $(seq 1 30); do
    curl -fsS http://localhost:11434/api/tags >/dev/null 2>&1 && break
    sleep 1
  done
fi

echo ">> Baixando $BASE_MODEL..."
ollama pull "$BASE_MODEL"

echo ">> Criando o modelo 'rarness-coder' (contexto 8K, temperatura 0.2)..."
TMP_MODELFILE="$(mktemp)"
sed "s|^FROM .*|FROM $BASE_MODEL|" "$ROOT/models/Modelfile.rarness-coder" > "$TMP_MODELFILE"
ollama create rarness-coder -f "$TMP_MODELFILE"
rm -f "$TMP_MODELFILE"

echo
echo "Pronto! Para usar no RARNESS, coloque no .env:"
echo "  AI_PROVIDER=ollama"
echo "  OLLAMA_MODEL=rarness-coder"
echo "Depois rode: python3 opencode.py"
