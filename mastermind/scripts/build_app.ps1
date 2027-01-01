$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$puzzlesPath = Join-Path $PSScriptRoot "puzzles.json"
$templatePath = Join-Path $root "src\template.html"
$outPath = Join-Path $root "index.html"

if (-not (Test-Path $puzzlesPath)) {
    throw "puzzles.json not found. Run scripts\generate_book.ps1 first."
}

$puzzlesJson = [System.IO.File]::ReadAllText($puzzlesPath, [System.Text.Encoding]::UTF8).Trim()
$template = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8)

if (-not $template.Contains("__PUZZLE_BOOK_JSON__")) {
    throw "Template placeholder __PUZZLE_BOOK_JSON__ not found."
}

$finalHtml = $template.Replace("__PUZZLE_BOOK_JSON__", $puzzlesJson)
[System.IO.File]::WriteAllText($outPath, $finalHtml, [System.Text.Encoding]::UTF8)

$sizeKb = [Math]::Round((Get-Item $outPath).Length / 1024, 1)
Write-Host "Built self-contained Mastermind app: $outPath ($sizeKb KB)"
