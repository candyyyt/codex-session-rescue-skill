param(
    [Parameter(Mandatory = $true)]
    [string]$SessionPath,
    [string]$OutputPath = "",
    [int]$MaxItems = 80,
    [int]$MaxTextChars = 1200
)

$ErrorActionPreference = "Stop"

function Shorten {
    param([string]$Text, [int]$Max = 1200)
    if ([string]::IsNullOrWhiteSpace($Text)) { return "" }
    $clean = $Text -replace "`r", "" -replace "`0", ""
    if ($clean.Length -le $Max) { return $clean }
    return $clean.Substring(0, $Max) + "`n...[truncated]"
}

function Extract-Text {
    param($Value)
    if ($null -eq $Value) { return "" }
    if ($Value -is [string]) { return $Value }
    if ($Value.PSObject.Properties.Name -contains "text") { return [string]$Value.text }
    if ($Value.PSObject.Properties.Name -contains "content") { return Extract-Text $Value.content }
    try { return ($Value | ConvertTo-Json -Depth 8 -Compress) } catch { return [string]$Value }
}

function Extract-MessageContent {
    param($Content)
    if ($null -eq $Content) { return "" }
    if ($Content -is [string]) { return $Content }

    $parts = New-Object System.Collections.Generic.List[string]
    foreach ($part in @($Content)) {
        if ($null -eq $part) { continue }
        if ($part -is [string]) {
            $parts.Add($part)
            continue
        }
        foreach ($prop in @("text", "input_text", "output_text")) {
            if ($part.PSObject.Properties.Name -contains $prop -and $part.$prop) {
                $parts.Add([string]$part.$prop)
                break
            }
        }
    }
    return ($parts -join "`n")
}

function Add-UsefulItem {
    param(
        [System.Collections.Generic.List[object]]$Target,
        [string]$Role,
        [string]$Text,
        [string]$Kind = ""
    )
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    if ($Text -match "auth\.json|access[_-]?token|api[_-]?key|Authorization:\s*Bearer|private[_-]?key|client[_-]?secret|set-cookie|cookie:") {
        $Text = "[redacted possible credential-bearing event]"
    }
    $Target.Add([pscustomobject]@{
        role = $Role
        kind = $Kind
        text = Shorten $Text $MaxTextChars
    })
}

$resolved = Resolve-Path -LiteralPath $SessionPath -ErrorAction Stop
$lines = Get-Content -LiteralPath $resolved -Encoding UTF8
$items = New-Object System.Collections.Generic.List[object]

foreach ($line in $lines) {
    try { $obj = $line | ConvertFrom-Json -ErrorAction Stop } catch { continue }

    if ($obj.type -eq "session_meta" -and $obj.payload) {
        $meta = $obj.payload
        $summary = @(
            "session_id: $($meta.id)",
            "cwd: $($meta.cwd)",
            "originator: $($meta.originator)",
            "model_provider: $($meta.model_provider)"
        ) -join "`n"
        Add-UsefulItem $items "session_meta" $summary "session_meta"
        continue
    }

    if ($obj.type -eq "turn_context" -and $obj.payload) {
        $ctx = $obj.payload
        $summary = @(
            "turn_id: $($ctx.turn_id)",
            "cwd: $($ctx.cwd)",
            "workspace_roots: $($ctx.workspace_roots -join ', ')",
            "model: $($ctx.model)"
        ) -join "`n"
        Add-UsefulItem $items "turn_context" $summary "turn_context"
        continue
    }

    if ($obj.type -eq "event_msg" -and $obj.payload) {
        $payload = $obj.payload
        if ($payload.type -eq "user_message") {
            Add-UsefulItem $items "user" ([string]$payload.message) "event_msg"
            continue
        }
        if ($payload.type -eq "agent_message") {
            Add-UsefulItem $items "assistant" ([string]$payload.message) "event_msg"
            continue
        }
        continue
    }

    if ($obj.type -eq "response_item" -and $obj.payload) {
        $payload = $obj.payload
        if ($payload.type -eq "message") {
            $text = Extract-MessageContent $payload.content
            Add-UsefulItem $items ([string]$payload.role) $text "message"
            continue
        }
        if ($payload.type -eq "function_call_output") {
            Add-UsefulItem $items "tool_output" ([string]$payload.output) "function_call_output"
            continue
        }
        if ($payload.type -eq "custom_tool_call" -and $payload.name) {
            $text = "tool: $($payload.name)`nstatus: $($payload.status)`ninput:`n$(Shorten ([string]$payload.input) 800)"
            Add-UsefulItem $items "tool_call" $text "custom_tool_call"
            continue
        }
    }
}

$selected = $items | Select-Object -Last $MaxItems
$now = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss zzz")
$builder = New-Object System.Text.StringBuilder
[void]$builder.AppendLine("# Codex Session Handoff")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("- Source session: " + $resolved)
[void]$builder.AppendLine("- Exported at: $now")
[void]$builder.AppendLine("- Items included: $($selected.Count) of $($items.Count)")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Resume Prompt")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("Continue the task from this recovered Codex session. First inspect the current workspace files and git status, then reconcile them with the handoff below. Do not assume the transcript is newer than the filesystem.")
[void]$builder.AppendLine("")
[void]$builder.AppendLine("## Recent Session Context")
[void]$builder.AppendLine("")

$i = 1
foreach ($item in $selected) {
    [void]$builder.AppendLine("### $i. $($item.role)")
    [void]$builder.AppendLine("")
    [void]$builder.AppendLine('```text')
    [void]$builder.AppendLine($item.text)
    [void]$builder.AppendLine('```')
    [void]$builder.AppendLine("")
    $i++
}

if (-not $OutputPath) {
    $dir = Join-Path (Get-Location) "outputs"
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    $base = [IO.Path]::GetFileNameWithoutExtension($resolved)
    $OutputPath = Join-Path $dir "$base-handoff.md"
}

$outParent = Split-Path -Parent $OutputPath
if ($outParent -and -not (Test-Path -LiteralPath $outParent)) {
    New-Item -ItemType Directory -Path $outParent | Out-Null
}

$builder.ToString() | Set-Content -LiteralPath $OutputPath -Encoding UTF8
[pscustomobject]@{
    output = (Resolve-Path -LiteralPath $OutputPath).Path
    items_included = $selected.Count
    source = $resolved.Path
} | ConvertTo-Json -Depth 3
