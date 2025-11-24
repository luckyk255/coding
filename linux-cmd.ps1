# ==================== Linux Commands Compatibility ====================

Set-Alias -Name which -Value Get-Command -ErrorAction SilentlyContinue
Set-Alias -Name clear -Value Clear-Host -ErrorAction SilentlyContinue

function touch {
    param([string]$file)
    if (Test-Path $file) {
        (Get-Item $file).LastWriteTime = Get-Date
    } else {
        New-Item -ItemType File -Path $file -Force | Out-Null
    }
}

function head {
    param([string]$Path, [int]$n = 10)
    Get-Content $Path -Head $n
}

function tail {
    param([string]$Path, [int]$n = 10, [switch]$f)
    if ($f) {
        Get-Content $Path -Tail $n -Wait
    } else {
        Get-Content $Path -Tail $n
    }
}

function ll {
    param([string]$Path = ".")
    Get-ChildItem -Path $Path | Format-Table Mode, LastWriteTime, Length, Name -AutoSize
}

function la {
    param([string]$Path = ".")
    Get-ChildItem -Path $Path -Force | Format-Table Mode, LastWriteTime, Length, Name -AutoSize
}

function grep {
    param(
        [string]$Pattern,
        [Parameter(ValueFromPipeline=$true)][string]$InputObject,
        [string]$Path,
        [switch]$i
    )
    process {
        if ($Path) {
            $content = Get-Content $Path
            foreach ($line in $content) {
                $match = if ($i) { $line -imatch $Pattern } else { $line -cmatch $Pattern }
                if ($match) { Write-Output $line }
            }
        } else {
            $match = if ($i) { $InputObject -imatch $Pattern } else { $InputObject -cmatch $Pattern }
            if ($match) { Write-Output $InputObject }
        }
    }
}

# tree - Simple directory tree (no special characters)
function tree {
    param(
        [string]$Path = ".",
        [int]$Depth = 3
    )

    function Show-Tree {
        param($Path, $Level = 0, $MaxDepth)
        if ($Level -ge $MaxDepth) { return }

        $indent = "  " * $Level
        $items = Get-ChildItem -Path $Path -Force -ErrorAction SilentlyContinue

        foreach ($item in $items) {
            if ($item.PSIsContainer) {
                Write-Host "$indent- $($item.Name)/" -ForegroundColor Cyan
                Show-Tree -Path $item.FullName -Level ($Level + 1) -MaxDepth $MaxDepth
            } else {
                Write-Host "$indent- $($item.Name)"
            }
        }
    }

    Write-Host $Path -ForegroundColor Yellow
    Show-Tree -Path $Path -Level 0 -MaxDepth $Depth
}

function df {
    Get-PSDrive -PSProvider FileSystem | Where-Object {$_.Used -ne $null} | Select-Object Name,
    @{Name="Size(GB)";Expression={[math]::Round(($_.Used+$_.Free)/1GB,2)}},
    @{Name="Used(GB)";Expression={[math]::Round($_.Used/1GB,2)}},
    @{Name="Free(GB)";Expression={[math]::Round($_.Free/1GB,2)}},
    @{Name="Use%";Expression={[math]::Round($_.Used/($_.Used+$_.Free)*100,1)}} |
            Format-Table -AutoSize
}

function du {
    param([string]$Path = ".", [switch]$h)
    $size = (Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue |
            Measure-Object -Property Length -Sum).Sum
    if ($h) {
        if ($size -gt 1GB) {
            Write-Output "$([math]::Round($size/1GB,2)) GB"
        } elseif ($size -gt 1MB) {
            Write-Output "$([math]::Round($size/1MB,2)) MB"
        } elseif ($size -gt 1KB) {
            Write-Output "$([math]::Round($size/1KB,2)) KB"
        } else {
            Write-Output "$size B"
        }
    } else {
        Write-Output $size
    }
}

function top {
    while ($true) {
        Clear-Host
        Write-Host "Process Monitor (Ctrl+C to exit)" -ForegroundColor Cyan
        Get-Process | Sort-Object CPU -Descending | Select-Object -First 20 `
            Id, ProcessName,
        @{Name="CPU";Expression={[math]::Round($_.CPU,2)}},
        @{Name="Mem(MB)";Expression={[math]::Round($_.WorkingSet/1MB,2)}} |
                Format-Table -AutoSize
        Start-Sleep -Seconds 2
    }
}

function kill {
    param([int]$Id)
    Stop-Process -Id $Id -Force
}

function whoami {
    [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
}

function env {
    Get-ChildItem Env: | Format-Table Name, Value -AutoSize
}

function wget {
    param([string]$Url, [string]$O)
    if (!$O) { $O = Split-Path $Url -Leaf }
    try {
        Invoke-WebRequest -Uri $Url -OutFile $O
        Write-Host "Downloaded: $O" -ForegroundColor Green
    } catch {
        Write-Error "Download failed"
    }
}

function export {
    param([string]$Expression)
    if ($Expression -match '(.+)=(.+)') {
        $name = $Matches[1]
        $value = $Matches[2]
        Set-Item -Path "Env:$name" -Value $value
    }
}

if (Get-Command git -ErrorAction SilentlyContinue) {
    function gst { git status }
    function gaa { git add --all }
    function gcmsg { param([string]$msg) git commit -m $msg }
    function gp { git push }
    function gl { git pull }
    function glog { git log --oneline --decorate --graph --all }
}

Write-Host ""
Write-Host "Linux commands loaded!" -ForegroundColor Green
Write-Host "Available: touch, head, tail, ll, la, grep, tree, df, du, top, kill, whoami, env, wget, git shortcuts" -ForegroundColor Cyan
Write-Host ""
