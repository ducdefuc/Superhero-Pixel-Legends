# PostToolUse hook for Edit|Write: tidy and lint the Luau file Claude just changed.
# StyLua formats it in place (if stylua.toml exists), then Selene checks it (if selene.toml exists).
# Selene errors exit 2, so Claude sees them at once and fixes them. Everything else exits 0.
$ErrorActionPreference = 'Continue'
try { $in = [Console]::In.ReadToEnd() | ConvertFrom-Json } catch { exit 0 }
$file = $in.tool_input.file_path
if (-not $file -or $file -notmatch '\.luau?$' -or -not (Test-Path -LiteralPath $file)) { exit 0 }

$root = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { (Resolve-Path "$PSScriptRoot\..\..").Path }
$root = (Resolve-Path -LiteralPath $root).Path
$full = (Resolve-Path -LiteralPath $file).Path
$src = Join-Path $root 'src'
if (-not $full.StartsWith($src + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { exit 0 }

Set-Location -LiteralPath $root
$rel = $full.Substring($root.Length + 1) -replace '\\', '/'

# Skip paths that selene.toml excludes (e.g. vendored code kept as published).
if (Test-Path selene.toml) {
	$m = [regex]::Match((Get-Content selene.toml -Raw), 'exclude\s*=\s*\[([^\]]*)\]')
	if ($m.Success) {
		foreach ($g in [regex]::Matches($m.Groups[1].Value, '"([^"]+)"')) {
			$re = '^' + [regex]::Escape($g.Groups[1].Value).Replace('\*\*', '.*').Replace('\*', '.*') + '$'
			if ($rel -match $re) { exit 0 }
		}
	}
}

if (Test-Path stylua.toml) { & stylua --respect-ignores $rel *> $null }

# Only Selene's error lines count (it exits non-zero on warnings too). Its Roblox std wrongly rejects
# methods on constants such as Vector3.yAxis:Cross() and CFrame.identity:Lerp(); those are dropped.
if (Test-Path selene.toml) {
	$errors = @(& selene --display-style Quiet $rel 2>&1 | ForEach-Object { "$_" } | Where-Object {
		$_ -match ': error\[' -and
		-not ($_ -match 'error\[incorrect_standard_library_use\].*`(Vector3\.(xAxis|yAxis|zAxis|zero|one)|CFrame\.identity)` does not contain the field')
	})
	if ($errors.Count -gt 0) {
		[Console]::Error.WriteLine("Selene found errors in ${rel}. Fix them now:`n" + ($errors -join "`n"))
		exit 2
	}
}
exit 0
