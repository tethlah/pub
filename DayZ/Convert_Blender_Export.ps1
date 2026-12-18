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

$workingObj = Get-Item .
$sourceDir = "P:\@Baked_Textures\temp"
$targetDir = "$($workingObj.FullName)\data"
$workingObj.FullName -Match ".*Baked\sTextures\\(.*$)"
$modDir = $Matches[1]


if (!(Test-Path -Path $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir
}

if (Test-Path -Path $sourceDir) {
    $fileParams = @{
        Path        = $sourceDir
        Include     = "*.rvmat", "*.png"
        Depth       = 32
    }
    $files = Get-ChildItem @fileParams
    foreach ($file in $files) {
        if ($file.Name.Contains(".rvmat")) {
            $content = Get-Content $file.FullName | Select-Object -Skip 9
            $content = $content -replace "\@Baked_Textures\\temp", "${modDir}\data"
            $content = $content -replace "_NOHQ_0", "_nohq"
            $content = $content -replace "_SMDI_0", "_smdi"
            $content = $content -replace "_EM_0", "_em"
            Set-Content -Path $file.FullName -Value $content

            $fileNewName = $file.FullName.Replace("_0","")
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }

        if ($file.Name.Contains("_CO_0")) {
            $fileNewName = $file.FullName.Replace("_CO_0","_co")
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }
        if ($file.Name.Contains("_EM_0")) {
            $fileNewName = $file.FullName.Replace("_EM_0","_em")
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }
        if ($file.Name.Contains("_NOHQ_0")) {
            $fileNewName = $file.FullName.Replace("_NOHQ_0","_nohq")
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }
        if ($file.Name.Contains("_SMDI_0")) {
            $fileNewName = $file.FullName.Replace("_SMDI_0","_smdi")
            Rename-Item -Path $file.FullName -NewName $fileNewName
        }
    }

    $copyParams = @{
        Path        = "${sourceDir}\*"
        Destination = "${targetDir}\"
        Exclude     = "config.cpp"
        Force       = $true
    }
    Copy-Item @copyParams

    try {
        Remove-Item -Path $sourceDir -Recurse -Force
        Write-Output "`n$($workingObj.Name) files copied!`nPress any key to continue..." | Colorize-Info
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    } catch {
        Write-Output "`nCould not delete: ${sourceDir}" | Colorize-Error
        Write-Output "`nPress any key to continue..." | Colorize-Info
        $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
    return
} else {
    Write-Output "`nCould not find: ${sourceDir}" | Colorize-Error
    Write-Output "`nPress any key to continue..." | Colorize-Info
    $null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    return
}
