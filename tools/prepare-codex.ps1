# Run from codex/studio-34784 before each batch. Does not touch the main checkout.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$port = 34874
$place = Join-Path $PWD 'build/SuperheroPixelLegends-Codex-34784-AT3-sim.rbxl'
if ((git branch --show-current) -ne 'codex/studio-34784') { throw 'Use the designated Codex studio worktree.' }
git fetch origin main
if ($LASTEXITCODE) { throw 'Could not check origin/main.' }
foreach ($ref in 'main','origin/main') {
    git merge-base --is-ancestor $ref HEAD
    if ($LASTEXITCODE -eq 0) { continue }
    if ($LASTEXITCODE -ne 1) { throw "Cannot compare $ref" }
    if (git status --porcelain) { throw "Behind $ref with local work. Reconcile the changes before continuing." }
    git merge --ff-only $ref
    if ($LASTEXITCODE) { throw "Cannot fast-forward to $ref. Inspect the divergent commits." }
}
git log -1 --oneline
New-Item -ItemType Directory -Force build | Out-Null
$listener = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
if (-not $listener) {
    Start-Process -FilePath 'rojo' -ArgumentList @('serve','default.project.json','--address','127.0.0.1','--port','34874') -WorkingDirectory $PWD.Path -WindowStyle Hidden -RedirectStandardOutput (Join-Path $PWD 'build/rojo34874.log') -RedirectStandardError (Join-Path $PWD 'build/rojo34874.err')
    Start-Sleep -Seconds 2
} elseif ((Get-Process -Id $listener[0].OwningProcess).ProcessName -ne 'rojo') {
    throw 'Port 34874 is in use by another process.'
}
$info = (Invoke-WebRequest -UseBasicParsing "http://127.0.0.1:$port/api/rojo").Content
if ($info -is [byte[]]) { $info = [Text.Encoding]::UTF8.GetString($info) }
if ($info -notmatch 'projectName.{1,4}Superhero-Pixel-Legends') { throw 'Unexpected Rojo project on 34874.' }
Write-Host "Reuse the local Studio file $place on localhost:$port"
