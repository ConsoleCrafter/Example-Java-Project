@echo off
setlocal EnableExtensions

set "SCRIPT_DIR=%~dp0"
for %%I in ("%SCRIPT_DIR%..") do set "ROOT_DIR=%%~fI"
set "BUILD_FILE=%ROOT_DIR%\build.gradle"
set "SETTINGS_FILE=%ROOT_DIR%\settings.gradle"
set "JAVA_ROOT=%ROOT_DIR%\src\main\java"
set "BASE_PACKAGE=de.consolecrafter"

if "%~1"=="" goto usage

set "NEW_NAME=%~1"
set "NEW_VERSION=%~2"

powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference = 'Stop'; $q = [char]39; if ($env:NEW_NAME -cnotmatch '^[a-z][a-z0-9_]*$') { Write-Host 'Error: new name must match ^[a-z][a-z0-9_]*$ (for example: trash).'; exit 1 }; if ($env:NEW_VERSION -and $env:NEW_VERSION -cnotmatch '^[0-9][A-Za-z0-9._-]*$') { Write-Host 'Error: version must match ^[0-9][A-Za-z0-9._-]*$ (for example: 1.2.0).'; exit 1 }; $settingsText = [System.IO.File]::ReadAllText($env:SETTINGS_FILE); $nameMatch = [regex]::Match($settingsText, 'de\.consolecrafter\.([a-z][a-z0-9_]*)'); if (-not $nameMatch.Success) { Write-Host 'Error: could not read project name from settings.gradle.'; exit 1 }; $oldName = $nameMatch.Groups[1].Value; $buildText = [System.IO.File]::ReadAllText($env:BUILD_FILE); $utf8 = New-Object System.Text.UTF8Encoding($false); if ($env:NEW_NAME -ne $oldName) { $basePath = $env:BASE_PACKAGE.Replace('.', '\'); $oldDir = Join-Path $env:JAVA_ROOT ($basePath + '\' + $oldName); $newDir = Join-Path $env:JAVA_ROOT ($basePath + '\' + $env:NEW_NAME); if (-not (Test-Path -LiteralPath $oldDir)) { Write-Host ('Error: package directory not found: ' + $oldDir); exit 1 }; if (Test-Path -LiteralPath $newDir) { Write-Host ('Error: target package directory already exists: ' + $newDir); exit 1 }; Move-Item -LiteralPath $oldDir -Destination $newDir; $oldPackage = $env:BASE_PACKAGE + '.' + $oldName; $newPackage = $env:BASE_PACKAGE + '.' + $env:NEW_NAME; Get-ChildItem -LiteralPath $env:JAVA_ROOT -Recurse -Filter *.java | ForEach-Object { $text = [System.IO.File]::ReadAllText($_.FullName); $text = $text.Replace($oldPackage, $newPackage); [System.IO.File]::WriteAllText($_.FullName, $text, $utf8) }; $buildText = $buildText.Replace($oldPackage, $newPackage); $settingsText = $settingsText.Replace($oldPackage, $newPackage); [System.IO.File]::WriteAllText($env:SETTINGS_FILE, $settingsText, $utf8) }; if ($env:NEW_VERSION) { $lines = [regex]::Split($buildText, '\r?\n'); $versionDone = $false; for ($i = 0; $i -lt $lines.Length; $i++) { if (-not $versionDone -and $lines[$i] -match '^\s*version\s*=') { $lines[$i] = [regex]::Replace($lines[$i], '^\s*version\s*=.*$', ('version = ' + $q + $env:NEW_VERSION + $q)); $versionDone = $true } }; $buildText = [string]::Join([Environment]::NewLine, $lines) }; [System.IO.File]::WriteAllText($env:BUILD_FILE, $buildText, $utf8); $versionPattern = '(?m)^\s*version\s*=\s*' + $q + '([^' + $q + ']+)' + $q; $finalVersion = [regex]::Match([System.IO.File]::ReadAllText($env:BUILD_FILE), $versionPattern).Groups[1].Value; Write-Host ('Project: ' + $env:BASE_PACKAGE + '.' + $env:NEW_NAME + ' (version ' + $finalVersion + ')'); Write-Host ('Jar:     build\libs\' + $env:BASE_PACKAGE + '.' + $env:NEW_NAME + '-' + $finalVersion + '.jar'); Write-Host 'Build:   gradlew.bat clean build'; Write-Host ('Run:     java -jar build\libs\' + $env:BASE_PACKAGE + '.' + $env:NEW_NAME + '-' + $finalVersion + '.jar')"

exit /b %errorlevel%

:usage
echo Usage: %~nx0 ^<new-name^> [new-version]
echo Example: %~nx0 trash 1.2.0
exit /b 1
