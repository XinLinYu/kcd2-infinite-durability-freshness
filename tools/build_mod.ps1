#Requires -Version 7.0
param(
    [string]$GameDir = 'G:\SteamLibrary\steamapps\common\KingdomComeDeliverance2',
    [switch]$Deploy
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$ModId = 'infinite_durability_freshness'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$SrcRoot = Join-Path $ProjectRoot 'src'
$DistRoot = Join-Path (Join-Path $ProjectRoot 'dist') $ModId
$TablesPakPath = Join-Path $GameDir 'Data\Tables.pak'
$GeneratedItemXmlPath = Join-Path $SrcRoot ("Libs\Tables\item\item__{0}.xml" -f $ModId)
$LocalizationEntryName = "text__{0}.xml" -f $ModId

$ExcludedItemTables = @(
    'item__autotests.xml',
    'item__test.xml',
    'item__deprecated.xml'
)

$LocalizationStrings = @{
    'Chineses' = @{
        'idf_hud_active'   = '无限耐久与保鲜已生效'
        'idf_hud_enabled'  = '无限耐久与保鲜：已开启'
        'idf_hud_disabled' = '无限耐久与保鲜：已暂停'
    }
    'Chineset' = @{
        'idf_hud_active'   = '無限耐久與保鮮已生效'
        'idf_hud_enabled'  = '無限耐久與保鮮：已開啟'
        'idf_hud_disabled' = '無限耐久與保鮮：已暫停'
    }
    'Default' = @{
        'idf_hud_active'   = 'Infinite Durability & Freshness active'
        'idf_hud_enabled'  = 'Infinite Durability & Freshness: Enabled'
        'idf_hud_disabled' = 'Infinite Durability & Freshness: Paused'
    }
}

$GameLanguages = @(
    'Chineses', 'Chineset', 'Czech', 'English', 'French', 'German',
    'Italian', 'Japanese', 'Korean', 'Polish', 'Portuguese', 'Russian',
    'Spanish', 'Turkish', 'Ukrainian', 'Vietnamese'
)

function New-Utf8NoBomEncoding {
    return New-Object System.Text.UTF8Encoding($false)
}

function Escape-XmlText([string]$Value) {
    return [System.Security.SecurityElement]::Escape($Value)
}

function Assert-ValidXmlFile([string]$Path) {
    $doc = New-Object System.Xml.XmlDocument
    $doc.Load($Path)
}

# Walks End-of-Central-Directory, every Central Directory header, and every
# Local File Header to guarantee every entry uses ZIP method 0 (Stored) and
# extraFieldLength == 0 (no NTFS / extended timestamps rejected by CryPak).
function Assert-CryPakSafeZip([string]$PakPath) {
    $bytes = [System.IO.File]::ReadAllBytes($PakPath)
    if ($bytes.Length -lt 22) {
        throw "Invalid PAK file (too small): $PakPath"
    }

    $eocdOffset = -1
    $minSearch = [Math]::Max(0, $bytes.Length - 65557)
    for ($i = $bytes.Length - 22; $i -ge $minSearch; $i--) {
        if ($bytes[$i] -eq 0x50 -and $bytes[$i + 1] -eq 0x4B -and $bytes[$i + 2] -eq 0x05 -and $bytes[$i + 3] -eq 0x06) {
            $eocdOffset = $i
            break
        }
    }
    if ($eocdOffset -lt 0) {
        throw "Invalid PAK file (EOCD signature not found): $PakPath"
    }

    $entryCount = [BitConverter]::ToUInt16($bytes, $eocdOffset + 10)
    $cdOffset = [BitConverter]::ToUInt32($bytes, $eocdOffset + 16)
    if ($entryCount -le 0) {
        throw "Invalid PAK file (empty archive): $PakPath"
    }

    $pos = [int]$cdOffset
    for ($idx = 0; $idx -lt $entryCount; $idx++) {
        if ($pos + 46 -gt $bytes.Length) {
            throw "Corrupt central directory at entry $idx in: $PakPath"
        }
        $cdSig = [BitConverter]::ToUInt32($bytes, $pos)
        if ($cdSig -ne 0x02014B50) {
            throw "Invalid central directory signature at entry $idx in: $PakPath"
        }

        $cdMethod = [BitConverter]::ToUInt16($bytes, $pos + 10)
        $nameLen = [BitConverter]::ToUInt16($bytes, $pos + 28)
        $cdExtraLen = [BitConverter]::ToUInt16($bytes, $pos + 30)
        $commentLen = [BitConverter]::ToUInt16($bytes, $pos + 32)
        $localOffset = [int][BitConverter]::ToUInt32($bytes, $pos + 42)
        $entryName = [System.Text.Encoding]::UTF8.GetString($bytes, $pos + 46, $nameLen)

        if ($cdMethod -ne 0) {
            throw "CryPak check failed (CD method=$cdMethod != 0 Stored) for '$entryName' in: $PakPath"
        }
        if ($cdExtraLen -ne 0) {
            throw "CryPak check failed (CD extraLen=$cdExtraLen != 0) for '$entryName' in: $PakPath"
        }

        if ($localOffset + 30 -gt $bytes.Length) {
            throw "Corrupt local header offset for '$entryName' in: $PakPath"
        }
        $lfSig = [BitConverter]::ToUInt32($bytes, $localOffset)
        if ($lfSig -ne 0x04034B50) {
            throw "Invalid local header signature for '$entryName' in: $PakPath"
        }
        $lfMethod = [BitConverter]::ToUInt16($bytes, $localOffset + 8)
        $lfExtraLen = [BitConverter]::ToUInt16($bytes, $localOffset + 28)
        if ($lfMethod -ne 0) {
            throw "CryPak check failed (Local method=$lfMethod != 0 Stored) for '$entryName' in: $PakPath"
        }
        if ($lfExtraLen -ne 0) {
            throw "CryPak check failed (Local extraLen=$lfExtraLen != 0) for '$entryName' in: $PakPath"
        }

        $pos += 46 + $nameLen + $cdExtraLen + $commentLen
    }

    $verifyArchive = [System.IO.Compression.ZipFile]::OpenRead($PakPath)
    try {
        if ($verifyArchive.Entries.Count -ne $entryCount) {
            throw "Entry count mismatch in: $PakPath"
        }
    } finally {
        $verifyArchive.Dispose()
    }
}

function Write-CryPakFromDirectory([string]$SourceDir, [string]$OutputPak) {
    $outParent = Split-Path -Parent $OutputPak
    if (-not (Test-Path $outParent)) {
        [void](New-Item -ItemType Directory -Path $outParent -Force)
    }
    if (Test-Path $OutputPak) {
        Remove-Item $OutputPak -Force
    }

    $files = @(Get-ChildItem -Path $SourceDir -Recurse -File | Sort-Object FullName)
    if ($files.Count -eq 0) {
        throw "Source directory is empty: $SourceDir"
    }
    $baseLen = $SourceDir.TrimEnd('\', '/').Length + 1

    $archive = [System.IO.Compression.ZipFile]::Open($OutputPak, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in $files) {
            $relPath = $file.FullName.Substring($baseLen).Replace('\', '/')
            $entry = $archive.CreateEntry($relPath, [System.IO.Compression.CompressionLevel]::NoCompression)
            $inStream = [System.IO.File]::OpenRead($file.FullName)
            $outStream = $entry.Open()
            try {
                $inStream.CopyTo($outStream)
            } finally {
                $outStream.Dispose()
                $inStream.Dispose()
            }
        }
    } finally {
        $archive.Dispose()
    }

    Assert-CryPakSafeZip $OutputPak
}

function Write-SingleTextPak([string]$EntryName, [string]$Content, [string]$OutputPak) {
    $outParent = Split-Path -Parent $OutputPak
    if (-not (Test-Path $outParent)) {
        [void](New-Item -ItemType Directory -Path $outParent -Force)
    }
    if (Test-Path $OutputPak) {
        Remove-Item $OutputPak -Force
    }

    $archive = [System.IO.Compression.ZipFile]::Open($OutputPak, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $entry = $archive.CreateEntry($EntryName, [System.IO.Compression.CompressionLevel]::NoCompression)
        $writer = New-Object System.IO.StreamWriter($entry.Open(), (New-Utf8NoBomEncoding))
        try {
            $writer.Write($Content)
        } finally {
            $writer.Dispose()
        }
    } finally {
        $archive.Dispose()
    }

    Assert-CryPakSafeZip $OutputPak
}

function Build-ItemDecayPatchXml {
    if (-not (Test-Path $TablesPakPath)) {
        throw "Tables.pak not found at: $TablesPakPath"
    }

    $records = @{}
    $foodCount = 0
    $herbCount = 0
    $sourceFiles = New-Object System.Collections.Generic.List[string]

    $tablesZip = [System.IO.Compression.ZipFile]::OpenRead($TablesPakPath)
    try {
        $itemEntries = @($tablesZip.Entries |
            Where-Object {
                $_.FullName -like 'Libs/Tables/item/item*.xml' -and
                ($ExcludedItemTables -notcontains $_.Name)
            } |
            Sort-Object FullName)

        if ($itemEntries.Count -eq 0) {
            throw "No item XML tables found under Libs/Tables/item/ inside: $TablesPakPath"
        }

        foreach ($entry in $itemEntries) {
            $reader = New-Object System.IO.StreamReader($entry.Open())
            $xmlText = $reader.ReadToEnd()
            $reader.Dispose()

            $doc = New-Object System.Xml.XmlDocument
            $doc.LoadXml($xmlText)

            $matchedInFile = 0
            foreach ($tagName in @('Food', 'Herb')) {
                $nodes = $doc.GetElementsByTagName($tagName)
                foreach ($node in $nodes) {
                    $decayAttr = $node.Attributes['DecayTime']
                    $idAttr = $node.Attributes['Id']
                    if (-not $decayAttr -or -not $idAttr) {
                        continue
                    }

                    $decayVal = 0.0
                    $parsed = [double]::TryParse(
                        $decayAttr.Value,
                        [System.Globalization.NumberStyles]::Float,
                        [System.Globalization.CultureInfo]::InvariantCulture,
                        [ref]$decayVal
                    )
                    if (-not $parsed -or $decayVal -le 0) {
                        continue
                    }

                    $id = $idAttr.Value
                    if ($records.ContainsKey($id)) {
                        continue
                    }

                    $records[$id] = [PSCustomObject]@{
                        Tag  = $tagName
                        Id   = $id
                        Name = if ($node.Attributes['Name']) { $node.Attributes['Name'].Value } else { '' }
                    }
                    if ($tagName -eq 'Food') { $foodCount++ }
                    if ($tagName -eq 'Herb') { $herbCount++ }
                    $matchedInFile++
                }
            }

            if ($matchedInFile -gt 0) {
                $sourceFiles.Add(("{0} ({1})" -f $entry.Name, $matchedInFile))
            }
        }
    } finally {
        $tablesZip.Dispose()
    }

    if ($foodCount -le 0 -or $herbCount -le 0) {
        throw ("Extraction incomplete from {0}: Food={1}, Herb={2} (both must be > 0)" -f $TablesPakPath, $foodCount, $herbCount)
    }

    $sorted = $records.Values | Sort-Object Tag, Name, Id
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('<?xml version="1.0" encoding="us-ascii"?>')
    [void]$sb.AppendLine('<database xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" name="barbora" xsi:noNamespaceSchemaLocation="item.xsd">')
    [void]$sb.AppendLine("`t<!-- Auto-generated from Data/Tables.pak: $($sourceFiles -join ', ') -->")
    [void]$sb.AppendLine("`t<ItemClasses version=`"8`">")

    foreach ($rec in $sorted) {
        [void]$sb.AppendLine(("`t`t<{0} DecayTime=`"0`" Id=`"{1}`" />" -f $rec.Tag, $rec.Id))
    }

    [void]$sb.AppendLine("`t</ItemClasses>")
    [void]$sb.AppendLine('</database>')

    $parentDir = Split-Path -Parent $GeneratedItemXmlPath
    if (-not (Test-Path $parentDir)) {
        [void](New-Item -ItemType Directory -Path $parentDir -Force)
    }

    [System.IO.File]::WriteAllText($GeneratedItemXmlPath, $sb.ToString(), [System.Text.Encoding]::ASCII)
    Write-Output ("[1/5] Generated item PTF patch: {0} Food + {1} Herb ({2} total, partial attributes)" -f $foodCount, $herbCount, ($foodCount + $herbCount))
}

function Build-LocalizationPaks {
    $locDir = Join-Path $DistRoot 'Localization'
    if (-not (Test-Path $locDir)) {
        [void](New-Item -ItemType Directory -Path $locDir -Force)
    }

    foreach ($lang in $GameLanguages) {
        $table = if ($LocalizationStrings.ContainsKey($lang)) { $LocalizationStrings[$lang] } else { $LocalizationStrings['Default'] }
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.AppendLine('<Table>')
        foreach ($key in ($table.Keys | Sort-Object)) {
            $escaped = Escape-XmlText $table[$key]
            [void]$sb.AppendLine(("`t<Row><Cell>{0}</Cell><Cell>{1}</Cell><Cell>{1}</Cell></Row>" -f $key, $escaped))
        }
        [void]$sb.AppendLine('</Table>')

        $xmlContent = $sb.ToString()
        $checkDoc = New-Object System.Xml.XmlDocument
        $checkDoc.LoadXml($xmlContent)

        $pakPath = Join-Path $locDir ("{0}_xml.pak" -f $lang)
        Write-SingleTextPak $LocalizationEntryName $xmlContent $pakPath
    }

    Write-Output ("[4/5] Built {0} localization paks ({1}) in {2}" -f $GameLanguages.Count, $LocalizationEntryName, $locDir)
}

function Assert-CompleteModPackage([string]$ModDir, [string]$ExpectedSourceDir) {
    Assert-ValidXmlFile (Join-Path $ModDir 'mod.manifest')

    $dataPak = Join-Path $ModDir ("Data\{0}.pak" -f $ModId)
    if (-not (Test-Path $dataPak)) {
        throw "Missing Data PAK in staged deploy: $dataPak"
    }
    Assert-CryPakSafeZip $dataPak

    foreach ($lang in $GameLanguages) {
        $locPak = Join-Path $ModDir ("Localization\{0}_xml.pak" -f $lang)
        if (-not (Test-Path $locPak)) {
            throw "Missing localization PAK in staged deploy: $locPak"
        }
        Assert-CryPakSafeZip $locPak
    }

    $expectedFiles = @(Get-ChildItem -Path $ExpectedSourceDir -Recurse -File)
    $actualFiles = @(Get-ChildItem -Path $ModDir -Recurse -File)
    if ($actualFiles.Count -ne $expectedFiles.Count) {
        throw ("Deployed file count mismatch: expected={0}, actual={1}" -f $expectedFiles.Count, $actualFiles.Count)
    }

    $expectedBytes = ($expectedFiles | Measure-Object -Property Length -Sum).Sum
    $actualBytes = ($actualFiles | Measure-Object -Property Length -Sum).Sum
    if ($actualBytes -ne $expectedBytes) {
        throw ("Deployed byte size mismatch: expected={0}, actual={1}" -f $expectedBytes, $actualBytes)
    }
}

function Get-DeployPaths([string]$TargetModsDir) {
    $fullModsDir = [System.IO.Path]::GetFullPath($TargetModsDir).TrimEnd('\', '/')
    $modsParent = Split-Path -Parent $fullModsDir
    $workBase = Join-Path $modsParent '.mod_deploy_work'
    $workDir = Join-Path $workBase $ModId
    return [PSCustomObject]@{
        ModsDir   = $fullModsDir
        DeployDir = Join-Path $fullModsDir $ModId
        WorkBase  = $workBase
        WorkDir   = $workDir
        StageDir  = Join-Path $workDir 'staging'
        BackupDir = Join-Path $workDir 'backup'
    }
}

function Remove-EmptyDirectory([string]$DirPath) {
    if (-not (Test-Path $DirPath)) {
        return
    }
    $remaining = @(Get-ChildItem -Path $DirPath -Force)
    if ($remaining.Count -eq 0) {
        Remove-Item -Path $DirPath -Force
    }
}

function Recover-InterruptedDeploy([string]$TargetModsDir) {
    $paths = Get-DeployPaths $TargetModsDir
    $legacyStageDir = Join-Path $paths.ModsDir (".{0}.staging" -f $ModId)
    $legacyBackupDir = Join-Path $paths.ModsDir (".{0}.backup" -f $ModId)

    foreach ($staleStage in @($paths.StageDir, $legacyStageDir)) {
        if (Test-Path $staleStage) {
            Remove-Item -Path $staleStage -Recurse -Force
        }
    }

    foreach ($candidateBackup in @($paths.BackupDir, $legacyBackupDir)) {
        if (-not (Test-Path $candidateBackup)) {
            continue
        }
        if (-not (Test-Path $paths.DeployDir)) {
            if (-not (Test-Path $paths.ModsDir)) {
                [void](New-Item -ItemType Directory -Path $paths.ModsDir -Force)
            }
            Move-Item -Path $candidateBackup -Destination $paths.DeployDir
            Write-Output ("[deploy] Recovered previous version from interrupted swap: {0}" -f $candidateBackup)
            continue
        }
        Remove-Item -Path $candidateBackup -Recurse -Force
        Write-Output ("[deploy] Cleaned stale backup from interrupted swap: {0}" -f $candidateBackup)
    }

    Remove-EmptyDirectory $paths.WorkDir
    Remove-EmptyDirectory $paths.WorkBase
}

function Find-ModIdDirectories([string]$TargetModsDir) {
    $matchingDirs = New-Object System.Collections.Generic.List[string]
    if (-not (Test-Path $TargetModsDir)) {
        return $matchingDirs
    }

    foreach ($dir in @(Get-ChildItem -Path $TargetModsDir -Directory -Force)) {
        $manifestPath = Join-Path $dir.FullName 'mod.manifest'
        if (-not (Test-Path $manifestPath)) {
            continue
        }
        try {
            $doc = New-Object System.Xml.XmlDocument
            $doc.Load($manifestPath)
            $idNode = $doc.SelectSingleNode('/kcd_mod/info/modid')
            if ($idNode -and $idNode.InnerText.Trim() -eq $ModId) {
                $matchingDirs.Add([System.IO.Path]::GetFullPath($dir.FullName).TrimEnd('\', '/'))
            }
        } catch {
            continue
        }
    }

    return $matchingDirs
}

function Assert-NoDuplicateModIdInOtherDirs([string]$TargetModsDir, [string]$ExpectedDeployDir) {
    $expectedFull = [System.IO.Path]::GetFullPath($ExpectedDeployDir).TrimEnd('\', '/')
    $others = @(Find-ModIdDirectories $TargetModsDir | Where-Object { $_ -ine $expectedFull })
    if ($others.Count -gt 0) {
        throw ("Duplicate Mod ID '{0}' detected in other Mods directories before swap (existing installation preserved): [{1}]" -f $ModId, ($others -join ', '))
    }
}

function Assert-UniqueModIdInModsDir([string]$TargetModsDir, [string]$ExpectedDeployDir) {
    $expectedFull = [System.IO.Path]::GetFullPath($ExpectedDeployDir).TrimEnd('\', '/')
    $matchingDirs = @(Find-ModIdDirectories $TargetModsDir)
    if ($matchingDirs.Count -ne 1 -or $matchingDirs[0] -ine $expectedFull) {
        throw ("Duplicate or missing Mod ID '{0}' in {1}: found [{2}]" -f $ModId, $TargetModsDir, ($matchingDirs -join ', '))
    }
}

function Deploy-ModSafely([string]$SourceDistDir, [string]$TargetModsDir) {
    if (-not (Test-Path $TargetModsDir)) {
        [void](New-Item -ItemType Directory -Path $TargetModsDir -Force)
    }

    $paths = Get-DeployPaths $TargetModsDir

    # Recover or clean any interrupted swap before checking duplicates or staging.
    Recover-InterruptedDeploy $TargetModsDir

    # Refuse to replace the existing installation if another directory in Mods shares our Mod ID.
    Assert-NoDuplicateModIdInOtherDirs $TargetModsDir $paths.DeployDir

    if (-not (Test-Path $paths.WorkDir)) {
        [void](New-Item -ItemType Directory -Path $paths.WorkDir -Force)
    }

    try {
        Copy-Item -Path $SourceDistDir -Destination $paths.StageDir -Recurse -Force
        Assert-CompleteModPackage $paths.StageDir $SourceDistDir
    } catch {
        if (Test-Path $paths.StageDir) {
            Remove-Item $paths.StageDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        Remove-EmptyDirectory $paths.WorkDir
        Remove-EmptyDirectory $paths.WorkBase
        throw
    }

    $hadExisting = Test-Path $paths.DeployDir
    if ($hadExisting) {
        Move-Item -Path $paths.DeployDir -Destination $paths.BackupDir
    }

    try {
        Move-Item -Path $paths.StageDir -Destination $paths.DeployDir
        Assert-CompleteModPackage $paths.DeployDir $SourceDistDir
        Assert-UniqueModIdInModsDir $TargetModsDir $paths.DeployDir
    } catch {
        if (Test-Path $paths.DeployDir) {
            Remove-Item $paths.DeployDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        if ($hadExisting -and (Test-Path $paths.BackupDir)) {
            Move-Item -Path $paths.BackupDir -Destination $paths.DeployDir -ErrorAction SilentlyContinue
        }
        if (Test-Path $paths.StageDir) {
            Remove-Item $paths.StageDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        Remove-EmptyDirectory $paths.WorkDir
        Remove-EmptyDirectory $paths.WorkBase
        throw
    }

    if ($hadExisting -and (Test-Path $paths.BackupDir)) {
        Remove-Item $paths.BackupDir -Recurse -Force
    }
    Remove-EmptyDirectory $paths.WorkDir
    Remove-EmptyDirectory $paths.WorkBase

    Write-Output ("[5/5] Safely deployed (external staging + verified) to: {0}" -f $paths.DeployDir)
}

Write-Output ("=== Building {0} (PowerShell {1}) ===" -f $ModId, $PSVersionTable.PSVersion)

# When deploying, recover any interrupted prior swap BEFORE running build steps,
# so a build failure never leaves the previous version stranded in backup.
if ($Deploy) {
    Recover-InterruptedDeploy (Join-Path $GameDir 'Mods')
}

Build-ItemDecayPatchXml

# Validate all XML files before packaging
Assert-ValidXmlFile (Join-Path $ProjectRoot 'mod.manifest')
Get-ChildItem -Path $SrcRoot -Recurse -Filter '*.xml' | ForEach-Object {
    Assert-ValidXmlFile $_.FullName
}
Write-Output '[2/5] XML validation passed for mod.manifest and all PTF tables'

# Prepare clean dist folder
if (Test-Path $DistRoot) {
    Remove-Item $DistRoot -Recurse -Force
}
[void](New-Item -ItemType Directory -Path $DistRoot -Force)
Copy-Item (Join-Path $ProjectRoot 'mod.manifest') (Join-Path $DistRoot 'mod.manifest') -Force

# Pack Data/<modid>.pak
$dataPakPath = Join-Path $DistRoot ("Data\{0}.pak" -f $ModId)
Write-CryPakFromDirectory $SrcRoot $dataPakPath
Write-Output ("[3/5] Packed Data PAK: {0} ({1} bytes, Stored)" -f $dataPakPath, (Get-Item $dataPakPath).Length)

# Pack Localization/<Lang>_xml.pak
Build-LocalizationPaks

if ($Deploy) {
    Deploy-ModSafely $DistRoot (Join-Path $GameDir 'Mods')
    return
}

Write-Output ("[5/5] Build ready at: {0} (pass -Deploy to sync to game Mods folder)" -f $DistRoot)
