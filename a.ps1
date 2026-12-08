[CmdletBinding(DefaultParameterSetName = 'Text')]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Text')]
    [string]$Text,

    [Parameter(Mandatory = $true, ParameterSetName = 'File')]
    [string]$Path,

    [string]$JsonPath
)

$ErrorActionPreference = 'Stop'

# Cyrillic characters that are commonly confused with Latin letters.
# Keys are Cyrillic characters; values are their Latin lookalikes.
$confusables = @{
    [char]0x0430 = 'a' # а
    [char]0x0435 = 'e' # е
    [char]0x043E = 'o' # о
    [char]0x0440 = 'p' # р
    [char]0x0441 = 'c' # с
    [char]0x0445 = 'x' # х
    [char]0x0443 = 'y' # у
    [char]0x0456 = 'i' # і (Ukrainian)
    [char]0x0458 = 'j' # ј (Serbian/Macedonian)
    [char]0x04CF = 'l' # ӏ (Palochka)
}

if ($PSCmdlet.ParameterSetName -eq 'File') {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Input file not found: $Path"
    }
    $Text = Get-Content -LiteralPath $Path -Raw
}

$results = [System.Collections.Generic.List[object]]::new()
$line = 1
$column = 0

for ($i = 0; $i -lt $Text.Length; $i++) {
    $character = $Text[$i]
    if ($character -eq "`n") {
        $line++
        $column = 0
        continue
    }

    $column++
    if ($confusables.ContainsKey($character)) {
        $codePoint = [int]$character
        $results.Add([PSCustomObject]@{
            Character       = [string]$character
            LatinLookalike  = $confusables[$character]
            CodePoint       = ('U+{0:X4}' -f $codePoint)
            UnicodeCategory  = [Globalization.CharUnicodeInfo]::GetUnicodeCategory($character).ToString()
            Line            = $line
            Column          = $column
            Index           = $i
        })
    }
}

if ($results.Count -eq 0) {
    Write-Host 'No configured Cyrillic homoglyphs found.' -ForegroundColor Green
}
else {
    Write-Host ("Found {0} configured Cyrillic homoglyph(s):" -f $results.Count) -ForegroundColor Yellow
    foreach ($item in $results) {
        Write-Host ("  {0}  {1}  resembles Latin '{2}'  (line {3}, column {4})" -f `
            $item.Character, $item.CodePoint, $item.LatinLookalike, $item.Line, $item.Column) `
            -ForegroundColor Yellow
    }
}

if ($JsonPath) {
    $results | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $JsonPath -Encoding utf8
    Write-Host "JSON report written to: $JsonPath" -ForegroundColor Cyan
}

# Also emit structured objects for piping to other PowerShell commands.
$results
