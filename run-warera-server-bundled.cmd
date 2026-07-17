@echo off
cd /d C:\Users\kschw\Documents\Codex\marsls-tool-upload-20260717
set PORT=4173
echo Starting WarEra toolbox on http://localhost:%PORT%
"C:\Users\kschw\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe" "src\server.mjs"
pause
