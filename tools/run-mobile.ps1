[CmdletBinding()]
param(
    [string]$AvdName = 'Pixel_9a',
    [int]$BootTimeoutSeconds = 240,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$workspacePath = Split-Path $PSScriptRoot -Parent
$mobilePath = Join-Path $workspacePath 'mobile'
$originalTemp = $env:TEMP
$originalTmp = $env:TMP
$locationPushed = $false
$launcherLock = $null
try {
    $sdkPath = $env:ANDROID_HOME
    if (-not $sdkPath) { $sdkPath = $env:ANDROID_SDK_ROOT }
    if (-not $sdkPath) { $sdkPath = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
    $adbExe = Join-Path $sdkPath 'platform-tools\adb.exe'
    $emulatorExe = Join-Path $sdkPath 'emulator\emulator.exe'
    foreach ($requiredFile in @($adbExe, $emulatorExe)) {
        if (-not (Test-Path -LiteralPath $requiredFile)) { throw "Android SDK tool missing: $requiredFile" }
    }
    $flutterCommand = Get-Command flutter -ErrorAction Stop
    $cachePath = Join-Path $mobilePath '.dart_tool'
    New-Item -ItemType Directory -Force -Path $cachePath | Out-Null
    try {
        $launcherLock = [IO.File]::Open((Join-Path $cachePath 'emulator-launch.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
    } catch { throw 'This project already has a mobile launcher running. Use that terminal, or stop it before launching again.' }

    $javaTemp = Join-Path $cachePath 'java-tmp'
    New-Item -ItemType Directory -Force -Path $javaTemp | Out-Null
    $env:TEMP = $javaTemp
    $env:TMP = $javaTemp
    & $adbExe start-server
    if ($LASTEXITCODE -ne 0) { throw 'ADB could not start.' }

    function Find-SelectedEmulator {
        $deviceLines = & $adbExe devices
        foreach ($deviceLine in $deviceLines) {
            if ($deviceLine -match '^(emulator-\d+)\s+device\b') {
                $candidateSerial = $Matches[1]
                $candidateName = & $adbExe -s $candidateSerial emu avd name 2>$null
                if ($candidateName -contains $AvdName) { return $candidateSerial }
            }
        }
    }

    $serial = Find-SelectedEmulator
    if (-not $serial) {
        $availableAvds = & $emulatorExe -list-avds
        if ($availableAvds -notcontains $AvdName) {
            throw "AVD '$AvdName' is missing. Select an existing device with -AvdName. Available: $($availableAvds -join ', ')"
        }
        # Reuse an instance already booting; never wipe its data or start a duplicate.
        $escapedAvd = [regex]::Escape($AvdName)
        $running = Get-CimInstance Win32_Process -Filter "name='qemu-system-x86_64.exe'" |
            Where-Object { $_.CommandLine -match "-avd\s+`"?$escapedAvd(?:`"|\s|$)" }
        if (-not $running) {
            $emulatorLog = Join-Path $cachePath 'emulator.log'
            Write-Host "Cold-booting $AvdName (saved app data is retained)..."
            Start-Process -FilePath $emulatorExe -ArgumentList @('-avd', $AvdName, '-no-snapshot', '-gpu', 'host', '-no-boot-anim', '-cores', '4') -WindowStyle Normal -RedirectStandardOutput $emulatorLog -RedirectStandardError (Join-Path $cachePath 'emulator-error.log') | Out-Null
        }
    }

    $bootDeadline = (Get-Date).AddSeconds($BootTimeoutSeconds)
    $reconnected = $false
    Write-Host 'Waiting for Android and its package manager...'
    do {
        if (-not $serial) { $serial = Find-SelectedEmulator }
        if ($serial) {
            $bootComplete = & $adbExe -s $serial shell getprop sys.boot_completed 2>$null
            if ($bootComplete -eq '1') {
                $packageManager = & $adbExe -s $serial shell pm path android 2>$null
                if ($packageManager -match '^package:') { break }
            }
        }
        if (-not $reconnected -and (Get-Date) -gt $bootDeadline.AddSeconds(-$BootTimeoutSeconds + 45)) {
            & $adbExe reconnect offline | Out-Null
            $reconnected = $true
        }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $bootDeadline)
    if ($bootComplete -ne '1' -or -not ($packageManager -match '^package:')) {
        throw "Android did not finish booting in $BootTimeoutSeconds seconds. Cold boot '$AvdName' in Device Manager, close unused emulators, then retry. Logs: $cachePath"
    }
    Write-Host "Ready: $AvdName ($serial)"
    if (-not $CheckOnly) {
        Push-Location -LiteralPath $mobilePath
        $locationPushed = $true
        & $flutterCommand.Source run -d $serial
        if ($LASTEXITCODE -ne 0) { throw "Flutter run failed (exit $LASTEXITCODE). Read the error above before retrying." }
    }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
} finally {
    if ($locationPushed) { Pop-Location }
    $env:TEMP = $originalTemp
    $env:TMP = $originalTmp
    if ($launcherLock) { $launcherLock.Dispose() }
}
