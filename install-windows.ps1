param(
    [string]$Root = "",
    [switch]$Uninstall,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Src = Join-Path $ScriptDir "ru-RU"

function Fail([string]$Message) {
    Write-Host ""
    Write-Host "Ошибка: $Message" -ForegroundColor Red
    exit 1
}

function Get-NewestVersionDir([string]$Dir) {
    if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { return $null }
    $candidates = @()
    foreach ($sub in Get-ChildItem -LiteralPath $Dir -Directory -ErrorAction SilentlyContinue) {
        $exe = Join-Path $sub.FullName "Fusion360.exe"
        $st = Join-Path $sub.FullName "StringTable"
        if ((Test-Path -LiteralPath $exe -PathType Leaf) -and (Test-Path -LiteralPath $st -PathType Container)) {
            $item = Get-Item -LiteralPath $exe
            $candidates += [pscustomobject]@{
                Path = $sub.FullName
                LastWriteTime = $item.LastWriteTime
            }
        }
    }
    if ($candidates.Count -eq 0) { return $null }
    return ($candidates | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Path
}

function Resolve-FusionRoot([string]$Given) {
    if (-not (Test-Path -LiteralPath $Given -PathType Container)) {
        Fail "Папка не найдена: $Given"
    }
    $exe = Join-Path $Given "Fusion360.exe"
    $st = Join-Path $Given "StringTable"
    if ((Test-Path -LiteralPath $exe -PathType Leaf) -and (Test-Path -LiteralPath $st -PathType Container)) {
        return (Resolve-Path -LiteralPath $Given).Path
    }
    $found = Get-NewestVersionDir (Resolve-Path -LiteralPath $Given).Path
    if ($found) { return $found }
    Fail "В папке не найдены Fusion360.exe и StringTable: $Given"
}

function Find-FusionRoot {
    if ($Root -ne "") {
        return (Resolve-FusionRoot $Root)
    }

    $prodRoots = @()
    if ($env:LOCALAPPDATA) { $prodRoots += (Join-Path $env:LOCALAPPDATA "Autodesk\webdeploy\production") }
    if ($env:APPDATA) { $prodRoots += (Join-Path $env:APPDATA "Autodesk\webdeploy\production") }
    if ($env:ProgramData) { $prodRoots += (Join-Path $env:ProgramData "Autodesk\webdeploy\production") }
    $prodRoots += "C:\Program Files\Autodesk\webdeploy\production"
    $prodRoots += "C:\Program Files (x86)\Autodesk\webdeploy\production"

    $found = @()
    foreach ($prodRoot in $prodRoots) {
        if (-not (Test-Path -LiteralPath $prodRoot -PathType Container)) { continue }
        foreach ($sub in Get-ChildItem -LiteralPath $prodRoot -Directory -ErrorAction SilentlyContinue) {
            $exe = Join-Path $sub.FullName "Fusion360.exe"
            $st = Join-Path $sub.FullName "StringTable"
            if ((Test-Path -LiteralPath $exe -PathType Leaf) -and (Test-Path -LiteralPath $st -PathType Container)) {
                $item = Get-Item -LiteralPath $exe
                $found += [pscustomobject]@{
                    Path = $sub.FullName
                    LastWriteTime = $item.LastWriteTime
                }
            }
        }
    }

    if ($found.Count -eq 0) {
        Write-Host ""
        Write-Host "Ошибка: установка Fusion 360 не найдена." -ForegroundColor Red
        Write-Host "Ожидаемые пути: %LOCALAPPDATA%\Autodesk\webdeploy\production\<версия>"
        Write-Host "Укажите папку явно, например:"
        Write-Host '  .\install-windows.ps1 -Root "$env:LOCALAPPDATA\Autodesk\webdeploy\production\<id>"'
        exit 1
    }

    return ($found | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Path
}

function Copy-TreeContent([string]$From, [string]$To) {
    if (-not (Test-Path -LiteralPath $From -PathType Container)) {
        Fail "Исходная папка не найдена: $From"
    }
    if (Test-Path -LiteralPath $To) {
        Remove-Item -LiteralPath $To -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $To | Out-Null
    Get-ChildItem -LiteralPath $From -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $To -Recurse -Force
    }
}

$FusionRoot = Find-FusionRoot
if (-not $FusionRoot) { Fail "Не удалось определить папку установки Fusion 360." }

Write-Host "Fusion install: $FusionRoot"

if (-not $Uninstall) {
    $srcSt = Join-Path $Src "StringTable"
    if (-not (Test-Path -LiteralPath $srcSt -PathType Container)) {
        Fail "В репозитории нет папки ru-RU\StringTable: $srcSt"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $srcSt "NaFusionUI10.xml") -PathType Leaf)) {
        Fail "Файлы локализации выглядят неполными: $srcSt"
    }
}

if (-not $Force) {
    $running = Get-Process -Name "Fusion360" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Host ""
        Write-Host "Ошибка: Fusion 360 запущен. Полностью закройте Fusion и запустите установщик снова" -ForegroundColor Red
        Write-Host "(или используйте -Force, если уверены). Языковые файлы читаются при старте."
        exit 1
    }
}

if ($Uninstall) {
    $targets = @(
        (Join-Path $FusionRoot "StringTable\ru-RU"),
        (Join-Path $FusionRoot "ru-RU"),
        (Join-Path $FusionRoot "Neutron\UI\Base\Resources\Walkthrough\Configs\Strings\ru-RU"),
        (Join-Path $FusionRoot "Applications\CAM360\translations\russian_ru.xml")
    )
    foreach ($t in $targets) {
        if (Test-Path -LiteralPath $t) {
            Remove-Item -LiteralPath $t -Recurse -Force
            Write-Host "removed: $t"
        }
    }
    Write-Host ""
    Write-Host "Русская локализация удалена. Перезапустите Fusion 360, чтобы вернуть исходный интерфейс."
    exit 0
}

# 1. Main UI strings (StringTable).
Copy-TreeContent (Join-Path $Src "StringTable") (Join-Path $FusionRoot "StringTable\ru-RU")
Write-Host "installed: $(Join-Path $FusionRoot 'StringTable\ru-RU')"

# 2. Top-level Qt locale folder (English fallbacks).
$qtDir = Join-Path $FusionRoot "ru-RU"
if (-not (Test-Path -LiteralPath $qtDir)) {
    $enDir = Join-Path $FusionRoot "en-US"
    if (Test-Path -LiteralPath $enDir -PathType Container) {
        Copy-TreeContent $enDir $qtDir
        Write-Host "installed: $qtDir (Qt fallbacks from en-US)"
    } else {
        New-Item -ItemType Directory -Force -Path $qtDir | Out-Null
    }
}

# 3. Walkthrough tour strings.
$wtSrc = Join-Path $Src "Neutron\UI\Base\Resources\Walkthrough\Configs\Strings\ru-RU\resources.json"
$wtDstDir = Join-Path $FusionRoot "Neutron\UI\Base\Resources\Walkthrough\Configs\Strings\ru-RU"
if (Test-Path -LiteralPath $wtSrc -PathType Leaf) {
    New-Item -ItemType Directory -Force -Path $wtDstDir | Out-Null
    Copy-Item -LiteralPath $wtSrc -Destination (Join-Path $wtDstDir "resources.json") -Force
    Write-Host "installed: $(Join-Path $wtDstDir 'resources.json')"
}

# 4. Optional CAM360 locale table.
$camSrc = Join-Path $Src "CAM360\russian_ru.xml"
$camDir = Join-Path $FusionRoot "Applications\CAM360\translations"
if ((Test-Path -LiteralPath $camSrc -PathType Leaf) -and (Test-Path -LiteralPath $camDir -PathType Container)) {
    Copy-Item -LiteralPath $camSrc -Destination (Join-Path $camDir "russian_ru.xml") -Force
    Write-Host "installed: $(Join-Path $camDir 'russian_ru.xml')"
}

Write-Host ""
Write-Host "Готово. Теперь:"
Write-Host "  1. Запустите Fusion 360."
Write-Host '  2. Откройте Preferences -> General -> Language.'
Write-Host '  3. Выберите "Russian | Русский" (или "Русский | Русский").'
Write-Host "  4. Перезапустите Fusion 360."
