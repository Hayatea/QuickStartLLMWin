param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('wt', 'tabby')]
    [string]$Terminal,

    [Parameter(Mandatory = $true)]
    [ValidateSet('deepseek', 'glm', 'opus')]
    [string]$ModelKey,

    [Parameter(Mandatory = $true)]
    [string]$Path
)

$commands = @{
    deepseek = 'claude --dangerously-skip-permissions --model "deepseek-v4-pro[1M]"'
    glm      = 'claude --dangerously-skip-permissions --model "glm-5.2[1M]" --effort max'
    opus     = 'claude --dangerously-skip-permissions --model "claude-opus-4-8[1M]"'
}

function Quote-PowerShellLiteral {
    param([Parameter(Mandatory = $true)][string]$Value)
    return "'" + $Value.Replace("'", "''") + "'"
}

function Quote-CmdLiteral {
    param([Parameter(Mandatory = $true)][string]$Value)
    return '"' + $Value.Replace('"', '\"') + '"'
}

function Show-LaunchError {
    param([Parameter(Mandatory = $true)][string]$Message)

    try {
        Add-Type -AssemblyName PresentationFramework -ErrorAction Stop
        [System.Windows.MessageBox]::Show($Message, 'LLM context menu') | Out-Null
    } catch {
        Write-Error $Message
    }
}

function Write-LaunchLog {
    param([Parameter(Mandatory = $true)][string]$Message)

    try {
        $logPath = Join-Path $PSScriptRoot 'launch-llm-context-menu.log'
        $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
        Add-Content -LiteralPath $logPath -Value "[$timestamp] $Message"
    } catch {
    }
}

function Find-Tabby {
    $command = Get-Command tabby.exe -ErrorAction SilentlyContinue
    if ($command) {
        return $command.Source
    }

    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Tabby\Tabby.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\tabby\Tabby.exe'),
        (Join-Path $env:ProgramFiles 'Tabby\Tabby.exe')
    )

    if (${env:ProgramFiles(x86)}) {
        $candidates += (Join-Path ${env:ProgramFiles(x86)} 'Tabby\Tabby.exe')
    }

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) {
            return $candidate
        }
    }

    return $null
}

function Invoke-TabbyClipboardPaste {
    param([Parameter(Mandatory = $true)][string]$Text)

    try {
        Set-Clipboard -Value $Text -ErrorAction Stop
    } catch {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.Clipboard]::SetText($Text)
    }

    Add-Type -AssemblyName System.Windows.Forms
    $shell = New-Object -ComObject WScript.Shell
    $activated = $false

    for ($i = 0; $i -lt 20 -and -not $activated; $i++) {
        $process = Get-Process -Name Tabby -ErrorAction SilentlyContinue |
            Where-Object { $_.MainWindowHandle -ne 0 } |
            Select-Object -First 1

        if ($process) {
            $activated = [bool]$shell.AppActivate($process.Id)
        }

        if (-not $activated) {
            Start-Sleep -Milliseconds 250
        }
    }

    if (-not $activated) {
        Write-LaunchLog 'Could not activate Tabby window for clipboard paste'
        Show-LaunchError 'Could not activate Tabby window. The command has been copied to the clipboard.'
        return
    }

    Start-Sleep -Milliseconds 250
    [System.Windows.Forms.SendKeys]::SendWait('^v')
    Start-Sleep -Milliseconds 150
    [System.Windows.Forms.SendKeys]::SendWait('{ENTER}')
}

if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    Show-LaunchError "Directory not found: $Path"
    exit 1
}

$claudeCommand = $commands[$ModelKey]
$psCommand = "Set-Location -LiteralPath $(Quote-PowerShellLiteral $Path); Write-Host 'Launching: $claudeCommand'; $claudeCommand"
Write-LaunchLog "Terminal=$Terminal ModelKey=$ModelKey Path=$Path Command=$claudeCommand"

if ($Terminal -eq 'wt') {
    Start-Process -FilePath 'wt.exe' -ArgumentList @(
        '-d', $Path,
        'powershell.exe',
        '-NoExit',
        '-Command', $psCommand
    )
    exit 0
}

$tabby = Find-Tabby
if (-not $tabby) {
    Write-LaunchLog 'Tabby.exe not found'
    Show-LaunchError 'Tabby.exe was not found. Add Tabby to PATH or install it under LOCALAPPDATA\Programs\Tabby.'
    exit 1
}
Write-LaunchLog "Tabby=$tabby"

$wasRunning = [bool](Get-Process -Name Tabby -ErrorAction SilentlyContinue)
Write-LaunchLog "TabbyWasRunning=$wasRunning"

Start-Process -FilePath $tabby -ArgumentList @(
    'open',
    $Path
)

Start-Sleep -Milliseconds $(if ($wasRunning) { 2200 } else { 4500 })

Invoke-TabbyClipboardPaste -Text $claudeCommand
Write-LaunchLog "TabbyArgs=open $Path; clipboard-paste $claudeCommand"
exit 0
