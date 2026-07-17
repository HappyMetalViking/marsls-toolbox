$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$nodePath = "C:\Users\kschw\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
$logPath = Join-Path $projectRoot "warera-server-live.log"

Set-Location $projectRoot
$env:PORT = if ($env:PORT) { $env:PORT } else { "4173" }

"[$(Get-Date -Format o)] Starting WarEra toolbox on port $env:PORT with $nodePath" | Out-File -FilePath $logPath -Encoding utf8 -Append
& $nodePath "src/server.mjs" *>> $logPath
