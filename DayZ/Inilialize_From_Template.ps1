$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Green"
$PSV = $PSVersionTable.PSVersion
$PSVersion = "$($PSV.Major).$($PSV.Minor).$($PSV.Build).$($PSV.Revision)"

function Colorize-Action {process {Write-Host $_ -ForegroundColor DarkGray}}
function Colorize-Info {process {Write-Host $_ -ForegroundColor White}}
function Colorize-Warn {process {Write-Host $_ -ForegroundColor Yellow}}
function Colorize-Error {process {Write-Host $_ -ForegroundColor Red}}
function Colorize-Subtle {process {Write-Host $_ -ForegroundColor DarkCyan}}
function Header {cls; Write-Output "PS v${PSVersion}" | Colorize-Subtle}

function Validate {
    param (
        [ValidatePattern('^[a-zA-Z0-9\s]+$')]
        [string]$Name
    )
    return $Name
}

function Name-Prompt {
    param (
        [switch]$Err
    )

    Header
    if ($Err) {
        Write-Output "`nOnly spaces, A-Z, a-z, and 0-9 are allowed!" | Colorize-Error
    }

    Write-Output "`nBase class name must be alphanumeric (with spaces) ONLY!" | Colorize-Warn
    $response = Read-Host -Prompt "`nClass Name"

    try {
        $str = Validate -Name $response
        $title = (Get-Culture).TextInfo.ToTitleCase($str)
        $formatempTitle = $title.Replace(" ","_")
        $return = @{
            "title" = $title
            "class" = $formatempTitle
        }
    } catch {
        Name-Prompt -Err
    }

    return $return
}

$workingObj = Get-Item .
$destinationObj = $workingObj.Parent.Parent
$targetDir = "$($destinationObj.FullName)/$($workingObj.Name)"
$tempType = $workingObj.Name
$tempTitle = "_TITLE_"
$tempClass = "_CLASS_"

$name = Name-Prompt

if (Test-Path -Path $targetDir) {
    Write-Output "`nClass already exists in:  ${targetDir}" | Colorize-Error
    Write-Output "`nPress any key to continue..." | Colorize-Info
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
} else {
    $copyParams = @{
        Path        = $workingObj.FullName
        Destination = $destinationObj.FullName
        Exclude     = "create.ps1"
        Recurse     = $true
        Force       = $true
    }
    Copy-Item @copyParams

    $targetRename = $targetDir.Replace($tempType, $name.class)
    Rename-Item -Path $targetDir -NewName $targetRename
    $targetObj = Get-Item $targetRename

    $fileParams = @{
        Path        = $targetObj.FullName
        Include     = "*.blend", "*.cpp", "*.c"
        Depth       = 32
        Recurse     = $true
    }
    $files = Get-ChildItem @fileParams
    foreach ($file in $files) {
        if (!($file.Name.Contains(".blend"))) {
            $content = Get-Content $file.FullName
            $updateTitle = $content -replace $tempTitle, $name.title
            $updateClass = $updateTitle -replace $tempClass, $name.class
            Set-Content -Path $file.FullName -Value $updateClass
        }

        if ($file.Name.Contains($tempType)) {
            $fileNewName = $file.FullName.Replace($tempType,$name.class)
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }
    }

    Set-Clipboard -Value $name.class

    Write-Output "Created :$($targetObj.FullName)" | Colorize-Info
    Write-Output "Class name copied to clipboard..." Colorize-Info
    Write-Output "`nPress any key to continue..." | Colorize-Info
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}
