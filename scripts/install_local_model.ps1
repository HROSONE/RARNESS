# Instala o Ollama e o modelo open source de código recomendado para PCs com 8 GB de RAM (Windows).
# Uso: powershell -ExecutionPolicy Bypass -File scripts\install_local_model.ps1 [-Light]
param([switch]$Light)
$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$BaseModel = if ($Light) { "qwen2.5-coder:3b" } else { "qwen2.5-coder:7b" }

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
    Write-Host ">> Ollama não encontrado. Instalando via winget..."
    winget install --id Ollama.Ollama -e --accept-source-agreements --accept-package-agreements
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
}

try { Invoke-RestMethod http://localhost:11434/api/tags | Out-Null }
catch {
    Write-Host ">> Iniciando o servidor Ollama..."
    Start-Process ollama -ArgumentList "serve" -WindowStyle Hidden
    Start-Sleep -Seconds 5
}

Write-Host ">> Baixando $BaseModel..."
ollama pull $BaseModel

Write-Host ">> Criando o modelo 'rarness-coder' (contexto 8K, temperatura 0.2)..."
$Tmp = New-TemporaryFile
(Get-Content "$Root\models\Modelfile.rarness-coder") -replace '^FROM .*', "FROM $BaseModel" | Set-Content $Tmp
ollama create rarness-coder -f $Tmp
Remove-Item $Tmp

Write-Host ""
Write-Host "Pronto! Para usar no RARNESS, coloque no .env:"
Write-Host "  AI_PROVIDER=ollama"
Write-Host "  OLLAMA_MODEL=rarness-coder"
Write-Host "Depois rode: python opencode.py"
