$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$port = if ($env:PORT) { $env:PORT } else { "4173" }
$logPath = Join-Path $projectRoot "warera-server.log"

function Write-ServerLog($message) {
  "[$(Get-Date -Format o)] $message" | Out-File -FilePath $logPath -Encoding utf8 -Append
}

Set-Location $projectRoot
$nodeCommand = Get-Command node -ErrorAction SilentlyContinue
if (-not $nodeCommand) {
  $bundledNode = "C:\Users\kschw\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
  if (Test-Path $bundledNode) {
    $nodePath = $bundledNode
  } else {
    throw "Node.js wurde nicht gefunden. Bitte Node.js installieren oder 'npm run ui' in einer Node-Umgebung starten."
  }
} else {
  $nodePath = $nodeCommand.Source
}

Write-ServerLog "Starting WarEra toolbox on port $port"
$env:PORT = $port
& $nodePath "src/server.mjs"
