# Static checks for changed Luau files, plus a Rojo build.
#
#   Manual:     powershell -NoProfile -ExecutionPolicy Bypass -File .claude/hooks/check.ps1
#   Stop hook:  the same with -Hook. It reads the hook's JSON on stdin and exits 2 so Claude gets the
#               failures back and keeps working. After 3 failed attempts in a row it lets Claude stop
#               with a warning, so a check that can't pass never stalls a session.
#
# Only files changed against HEAD (plus new files) are checked, so old lint debt doesn't block work.
# Selene runs if selene.toml exists, StyLua --check if stylua.toml exists. Nothing here runs project
# code: Windows has no sandbox for hooks.
param([switch]$Hook)

$ErrorActionPreference = 'Continue'
$root = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { (Resolve-Path "$PSScriptRoot\..\..").Path }
Set-Location -LiteralPath $root

$sessionId = 'manual'
if ($Hook) {
	try {
		$in = [Console]::In.ReadToEnd() | ConvertFrom-Json
		if ($in.session_id) { $sessionId = $in.session_id }
	} catch {}
}
$counter = Join-Path $env:TEMP ("claude-check-" + ($sessionId -replace '[^\w-]', '') + ".count")

# Paths that selene.toml's `exclude` list keeps out of linting (e.g. vendored code).
$excludes = @()
if (Test-Path selene.toml) {
	$m = [regex]::Match((Get-Content selene.toml -Raw), 'exclude\s*=\s*\[([^\]]*)\]')
	if ($m.Success) {
		$excludes = [regex]::Matches($m.Groups[1].Value, '"([^"]+)"') | ForEach-Object {
			'^' + [regex]::Escape($_.Groups[1].Value).Replace('\*\*', '.*').Replace('\*', '.*') + '$'
		}
	}
}

# Changed and new files under src/ (deleted files left out).
$changed = @(git diff --name-only --diff-filter=d HEAD -- src 2>$null) + @(git ls-files --others --exclude-standard -- src 2>$null)
$changed = @($changed | Where-Object { $_ } | Sort-Object -Unique)
if ($changed.Count -eq 0) {
	Remove-Item -LiteralPath $counter -ErrorAction SilentlyContinue
	if (-not $Hook) { "OK: nothing under src/ has changed since the last commit." }
	exit 0
}
$luau = @($changed | Where-Object {
	$f = $_
	$f -match '\.luau?$' -and (Test-Path -LiteralPath $f) -and -not ($excludes | Where-Object { $f -match $_ })
})

$problems = New-Object System.Collections.Generic.List[string]

# Selene exits non-zero on warnings too, so only its error lines count. Its Roblox std also
# wrongly rejects methods on constants such as Vector3.yAxis:Cross() and CFrame.identity:Lerp();
# those false positives are dropped.
if ($luau.Count -gt 0 -and (Test-Path selene.toml)) {
	$errors = @(& selene --display-style Quiet @luau 2>&1 | ForEach-Object { "$_" } | Where-Object {
		$_ -match ': error\[' -and
		-not ($_ -match 'error\[incorrect_standard_library_use\].*`(Vector3\.(xAxis|yAxis|zAxis|zero|one)|CFrame\.identity)` does not contain the field')
	})
	if ($errors.Count -gt 0) { $problems.Add("SELENE (errors in changed files):`n" + ($errors -join "`n")) }
}

if ($luau.Count -gt 0 -and (Test-Path stylua.toml)) {
	$out = & stylua --check --respect-ignores --output-format=summary @luau 2>&1 | Out-String
	if ($LASTEXITCODE -ne 0) { $problems.Add("STYLUA (not formatted; run: stylua <file>):`n" + $out.Trim()) }
}

$place = Join-Path $env:TEMP ("claude-check-" + [guid]::NewGuid().ToString('N') + ".rbxl")
$out = & rojo build default.project.json -o $place 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) { $problems.Add("ROJO BUILD failed:`n" + $out.Trim()) }
Remove-Item -LiteralPath $place -ErrorAction SilentlyContinue

if ($problems.Count -eq 0) {
	Remove-Item -LiteralPath $counter -ErrorAction SilentlyContinue
	if (-not $Hook) { "OK: $($luau.Count) changed Luau file(s) pass; the place builds." }
	exit 0
}

$report = ($problems -join "`n`n")
$lines = $report -split "`n"
if ($lines.Count -gt 80) { $report = (($lines | Select-Object -First 80) -join "`n") + "`n... ($($lines.Count - 80) more lines; run .claude/hooks/check.ps1 to see all)" }

if (-not $Hook) {
	[Console]::Error.WriteLine($report)
	exit 1
}

$attempt = 1
if (Test-Path -LiteralPath $counter) { $attempt = 1 + [int](Get-Content -LiteralPath $counter -Raw) }
if ($attempt -gt 3) {
	Remove-Item -LiteralPath $counter -ErrorAction SilentlyContinue
	@{ systemMessage = "Static checks still fail after 3 attempts. Claude stopped anyway: run .claude/hooks/check.ps1 to see what is left." } | ConvertTo-Json -Compress
	exit 0
}
Set-Content -LiteralPath $counter -Value $attempt
[Console]::Error.WriteLine("Checks failed (attempt $attempt of 3). Fix these before finishing.`n`n$report`n`nIf a check itself is wrong rather than the code, don't work around it: say so in your reply.")
exit 2
