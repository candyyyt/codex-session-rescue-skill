param(
    [string]$CodexHome = $(if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME ".codex" }),
    [string]$Query = "",
    [int]$Limit = 25
)

$ErrorActionPreference = "Stop"

function Convert-JsonLine {
    param([string]$Line)
    try { return $Line | ConvertFrom-Json -ErrorAction Stop } catch { return $null }
}

function Get-SessionIdFromPath {
    param([string]$Path)
    $name = [IO.Path]::GetFileNameWithoutExtension($Path)
    if ($name -match "([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})") {
        return $Matches[1]
    }
    return ""
}

$codexHomePath = Resolve-Path -LiteralPath $CodexHome -ErrorAction Stop
$results = New-Object System.Collections.Generic.List[object]

$indexPath = Join-Path $codexHomePath "session_index.jsonl"
if (Test-Path -LiteralPath $indexPath) {
    Get-Content -LiteralPath $indexPath -Encoding UTF8 -ErrorAction SilentlyContinue | ForEach-Object {
        $item = Convert-JsonLine $_
        if ($null -ne $item) {
            $text = (($item.id, $item.thread_name, $item.updated_at) -join " ")
            if (-not $Query -or $text -like "*$Query*") {
                $results.Add([pscustomobject]@{
                    source = "session_index"
                    id = $item.id
                    title = $item.thread_name
                    updated_at = $item.updated_at
                    path = ""
                })
            }
        }
    }
}

$sessionsDir = Join-Path $codexHomePath "sessions"
if (Test-Path -LiteralPath $sessionsDir) {
    Get-ChildItem -LiteralPath $sessionsDir -Recurse -File -Filter "*.jsonl" |
        Sort-Object LastWriteTime -Descending |
        ForEach-Object {
            $path = $_.FullName
            $sample = ""
            try {
                $sample = (Get-Content -LiteralPath $path -Encoding UTF8 -TotalCount 80 -ErrorAction Stop) -join "`n"
            } catch {
                $sample = ""
            }
            $text = "$path $sample"
            if (-not $Query -or $text -like "*$Query*") {
                $results.Add([pscustomobject]@{
                    source = "session_file"
                    id = Get-SessionIdFromPath $path
                    title = ""
                    updated_at = $_.LastWriteTimeUtc.ToString("o")
                    path = $path
                })
            }
        }
}

$results |
    Sort-Object updated_at -Descending |
    Select-Object -First $Limit |
    ConvertTo-Json -Depth 4
