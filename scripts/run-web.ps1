& "$PSScriptRoot/build-web.ps1" -Development
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
node "$PSScriptRoot/serve-web.mjs"
