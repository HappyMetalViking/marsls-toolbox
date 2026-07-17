param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $ArgsFromUser
)

$bundledNode = Join-Path $env:USERPROFILE ".cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
$node = Get-Command node -ErrorAction SilentlyContinue

if (Test-Path $bundledNode) {
  & $bundledNode "$PSScriptRoot\src\warera-tool.mjs" @ArgsFromUser
  exit $LASTEXITCODE
}

if ($node) {
  & $node.Source "$PSScriptRoot\src\warera-tool.mjs" @ArgsFromUser
  exit $LASTEXITCODE
}

Write-Error "Node.js wurde nicht gefunden. Installiere Node.js oder passe warera.ps1 an."
exit 1
