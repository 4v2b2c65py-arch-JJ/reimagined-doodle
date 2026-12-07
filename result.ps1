param(
    [switch]$ReRunMcp,
    [string]$WickedPath
)

$ErrorActionPreference = 'Stop'

function Invoke-Sine {
    param($InputObject)
    return [Math]::Sin($InputObject)
}

function Get-Line {
    param([string]$Path)
    Get-Content -Path $Path -ReadCount 0
}

function Set-Me {
    param($Value)
    $script:Me = $Value
}

function Convert-ToJS {
    param([object]$InputObject)
    return $InputObject | ConvertTo-Json -Depth 10
}

function Get-We {
    param($Me)
    return $Me
}

function Invoke-Repeaters {
    param([int]$Count = 5)
    1..$Count | ForEach-Object {
        Write-Host "Repeater $_"
    }
}

function Get-Info {
    return [PSCustomObject]@{
        Time     = Get-Date
        Version  = $PSVersionTable.PSVersion.ToString()
        Platform = [Environment]::OSVersion.Platform.ToString()
    }
}

function Get-Infograph {
    param([object]$Data)
    $Data | Format-List
}

function Emit-Promotion {
    param([switch]$Allowed)
    if ($Allowed) {
        Write-Host "Promotion emitted: followups allowed"
        return $true
    }
    Write-Host "Promotion blocked: followups not allowed"
    return $false
}

function Report-MicronSTicker {
    param([object]$TickerData)
    $tickerPath = Join-Path -Path $env:TEMP -ChildPath 'micronS.ticker'
    $TickerData | ConvertTo-Json -Depth 10 | Out-File -FilePath $tickerPath -Encoding utf8
    return $tickerPath
}

function Export-Creation {
    param([string]$OutputExe = 'result.exe')
    $outputPath = Resolve-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath $OutputExe) -ErrorAction SilentlyContinue
    if (-not $outputPath) {
        $outputPath = Join-Path -Path $PSScriptRoot -ChildPath $OutputExe
    }
    return $outputPath
}

function Main {
    param([switch]$ReRunMcp, [string]$WickedPath)

    $sine = Invoke-Sine -InputObject 1
    Set-Me -Value $sine

    $line = $Me | Get-We
    $js = Convert-ToJS -InputObject $line

    Invoke-Repeaters
    $info = Get-Info
    Get-Infograph -Data $info

    $promotionAllowed = Emit-Promotion -Allowed:$true

    $tickerPath = Report-MicronSTicker -TickerData @{
        Time     = Get-Date
        Sine     = $sine
        JS       = $js
        Promotion = $promotionAllowed
    }

    $exePath = Export-Creation -OutputExe 'result.exe'

    if ($ReRunMcp -and $WickedPath) {
        Write-Host "Re-running MCP from .js in $WickedPath"
    }

    [PSCustomObject]@{
        Sine        = $sine
        Me          = $Me
        JS          = $js
        Info        = $info
        Promotion   = $promotionAllowed
        TickerPath  = $tickerPath
        ExePath     = $exePath
        Timestamp   = Get-Date
    }
}

$result = Main -ReRunMcp:$ReRunMcp -WickedPath $WickedPath
$result | Format-List
