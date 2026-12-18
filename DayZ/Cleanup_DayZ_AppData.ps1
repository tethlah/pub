$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Green"
$PSV = $PSVersionTable.PSVersion
$PSVersion = "$($PSV.Major).$($PSV.Minor).$($PSV.Build).$($PSV.Revision)"

function Colorize-Action {process {Write-Host $_ -ForegroundColor DarkGray}}
function Colorize-Info {process {Write-Host $_ -ForegroundColor White}}
function Colorize-Warn {process {Write-Host $_ -ForegroundColor Yellow}}
function Colorize-Error {process {Write-Host $_ -ForegroundColor Red}}
function Colorize-Subtle {process {Write-Host $_ -ForegroundColor DarkCyan}}
function Menu-Text ($text) {
    $color = "92"
    $e = [char]27
    Write-Host -NoNewLine "$e[${color}m$($text)${e}[0m"
}
function Header {cls; Write-Output "Scripted by Fidens the magnanimous and humble`nPS v${PSVersion}`n`n" | Colorize-Subtle}

function Validate {
    param (
        [ValidateRange(0, 30)]
        [int]$Age
    )
    return $Age
}

function Age-Prompt {
    param (
        [switch]$Err
    )

    Header
    if ($Err) {
        Write-Output "`nPlease enter a valid number for days to keep!" | Colorize-Error
    }

    Write-Output "`Cleanup .log, .RPT, and .mdmp files" | Colorize-Action
    Write-Output "`nMaximum of 30 days to keep" | Colorize-Info
    Write-Output "`nEnter 0 to remove all" | Colorize-Info
    $response = Read-Host -Prompt "`nMax age of files to keep (0-30)"

    try {
        $days = Validate -Age $response
    } catch {
        Age-Prompt -Err
    }

    return $days
}

function Remove-FilesWithProgress {
    param (
        [Parameter(Mandatory=$true)]
        [string]$Path,
        [Parameter(Mandatory=$true)]
        [string]$Extension,
        [Parameter(Mandatory=$true)]
        [int]$Days
    )

    $Cutoff = (Get-Date).AddDays(-$Days)
    $files = Get-ChildItem -Path $Path -Include "*.${Extension}" -File -Recurse | Where-Object { $_.LastWriteTime -lt $Cutoff }
    if ($files.Count -eq 0) {
        Write-Output "No files with extension '${Extension}' found in '${Path}'" | Colorize-Warn
        return
    }

    $total = $files.Count
    $currentFile = 0

    foreach ($file in $files) {
        $currentFile++
        $percent = [int](($currentFile / $total) * 100)

        Write-Progress -Activity "Deleting files..." -Status "Processing: $($file.Name)" -PercentComplete $percent -CurrentOperation "${currentFile} of ${total}"

        try {
            Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop
        }
        catch {
            Write-Output "Failed to delete $($file.FullName): $($_.Exception.Message)" | Colorize-Error
        }
    }

    Write-Progress -Activity "Deleting files..." -Status "Completed" -PercentComplete 100 -Completed
    Write-Output "Deleted ${total} files with extension '${Extension}'..." | Colorize-Info
}

function Kill-Processes {
    Write-Output "`n`nChecking that programs are closed..." | Colorize-Info

    $processes = "DayZ_x64", "DayZLauncher", "DZSALauncher", "Steam"
    foreach ($proc in $processes) {
        $procObj = Get-Process -Name $proc -ErrorAction SilentlyContinue
        if ($procObj -ne $null) {
            if ($proc -eq "Steam") {
                $script:steamDir = $procObj.Path
            }

            Write-Output "`n${proc} is running, killing process..." | Colorize-Warn
            Stop-Process -Name $proc

            $stopped = Get-Process | Where-Object {$_.HasExited}
            if ($proc -in $stopped.ProcessName) {
                Write-Output "${proc} Exited..." | Colorize-Info
            } else {
                Write-Output "Could not verify ${proc} closed, skipping cache clear..." | Colorize-Error
                $script:killed = $false
                Throw "error"
            }
        } else {
            Write-Output "`n${proc} not running..." | Colorize-Info
        }
    }
    $script:killed = $true
}

$dayzDir = "$($env:LOCALAPPDATA)\DayZ"
$script:steamDir = $null
$script:killed = $false

Header
Write-Output "`nThis will force quit DayZ, Launchers, and Steam if they are open!" | Colorize-Warn
Menu-Text "Would you like to clean up log/report files? [y/N] "
$selection = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
switch ($selection.Character) {
    y {
        try {
            Kill-Processes
            $extensions = "log", "RPT", "mdmp"
            $days = Age-Prompt
            foreach ($ext in $extensions) {
                Remove-FilesWithProgress -Path $dayzDir -Extension $ext -Days $days
            }
        } catch {
            Write-Output "`nCould not clean up log/report files!`n`n" | Colorize-Error
        }
    }
    default {
        Write-Output "`nSkipping log/report clean up...`n`n" | Colorize-Info
    }
}

pause

Header
Write-Output "`nThis will force quit DayZ, Launchers, and Steam if they are open!" | Colorize-Warn
Menu-Text "Would you like to backup and clear DayZ cache? [y/N] "
$selection = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
switch ($selection.Character) {
    y {
        try {
            if ($script:killed -ne $false) {
                Kill-Processes
            }
            $cacheDir = "${dayzDir}\DataCache"
            Move-Item "${cacheDir}\cache.ch" "${cacheDir}\cache.ch.bkup" -Force -ErrorAction Stop
            Write-Output "`nCache backup located at '${cacheDir}\cache.ch.bkup'`n" | Colorize-Info
        } catch {
            Write-Output "`nCould not backup and delete DayZ data cache!`n`n" | Colorize-Error
        }
    }
    default {
        Write-Output "`nSkipping data cache...`n`n" | Colorize-Info
    }
}

if ($script:killed -and $script:steamDir -ne $null) {
    Write-Output "`nRestarting Steam...`n`n" | Colorize-Info
    Start-Process -FilePath $script:steamDir
}

pause