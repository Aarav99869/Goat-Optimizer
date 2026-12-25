# ==============================================================================
# GoatOptimizer - Transparent & Interactive Windows Debloater
# Compatible with Windows 10 & Windows 11 (PowerShell 5.1+)
# ==============================================================================

function Show-Banner {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "   ____             _    ___        _   _           _              " -ForegroundColor Green
    Write-Host "  / ___| ___   __ _| |_ / _ \ _ __ | |_(_)_ __ ___ (_)_______ _ __ " -ForegroundColor Green
    Write-Host " | |  _ / _ \ / _`` | __| | | | '_ \| __| | '_ `` _ \| |_  / _ \ '__|" -ForegroundColor Green
    Write-Host " | |_| | (_) | (_| | |_| |_| | |_) | |_| | | | | | | |/ /  __/ |   " -ForegroundColor Green
    Write-Host "  \____|\___/ \__,_|\__|\___/| .__/ \__|_|_| |_| |_|_/___\___|_|   " -ForegroundColor Green
    Write-Host "                             |_|                                   " -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "  Interactive Windows Debloater & Optimizer" -ForegroundColor White
    Write-Host "  Nothing runs without your explicit [Y] confirmation." -ForegroundColor DarkGray
    Write-Host ""
}

function Ask-Consent {
    param (
        [string]$Title,
        [string[]]$Details,
        [string]$Warning = ""
    )

    Write-Host "------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "[STEP] $Title" -ForegroundColor Cyan
    Write-Host "What this is going to do:" -ForegroundColor White
    foreach ($line in $Details) {
        Write-Host "  - $line" -ForegroundColor Gray
    }
    if ($Warning -ne "") {
        Write-Host "  ! NOTE: $Warning" -ForegroundColor Yellow
    }
    Write-Host ""

    while ($true) {
        $choice = Read-Host "Proceed with this step? [Y] Yes  [N] No (Skip)  [Q] Quit"
        switch ($choice.Trim().ToUpper()) {
            "Y" { return "YES" }
            "YES" { return "YES" }
            "N" {
                Write-Host "-> Skipped." -ForegroundColor DarkYellow
                Write-Host ""
                return "NO"
            }
            "NO" {
                Write-Host "-> Skipped." -ForegroundColor DarkYellow
                Write-Host ""
                return "NO"
            }
            "Q" { return "QUIT" }
            "QUIT" { return "QUIT" }
            default { Write-Host "Please enter Y, N, or Q." -ForegroundColor Red }
        }
    }
}

function Set-RegValue {
    param (
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [string]$Type = "DWord"
    )
    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force -ErrorAction Stop
    }
    catch {
        Write-Host "  [!] Could not update $Path\$Name ($($_.Exception.Message))" -ForegroundColor DarkYellow
    }
}

function Invoke-GoatOptimizer {
    Show-Banner

    # 1. Check Administrator Privileges
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator
    )

    if (-not $isAdmin) {
        Write-Host "[!] GoatOptimizer requires Administrator privileges to modify system settings." -ForegroundColor Red
        Write-Host "    Please right-click PowerShell / Windows Terminal and select 'Run as Administrator'," -ForegroundColor Yellow
        Write-Host "    then run the command again." -ForegroundColor Yellow
        Write-Host ""
        return
    }

    Write-Host "Overview of upcoming prompts (you will approve or skip each one):" -ForegroundColor White
    Write-Host "  1. Create a System Restore Point (Recommended backup)" -ForegroundColor Gray
    Write-Host "  2. Remove pre-installed Windows consumer bloatware apps" -ForegroundColor Gray
    Write-Host "  3. Remove Xbox & Gaming overlay apps (optional)" -ForegroundColor Gray
    Write-Host "  4. Disable Windows telemetry, ads, and tracking" -ForegroundColor Gray
    Write-Host "  5. Clean up Start Menu & Taskbar (Bing search, Widgets, Copilot)" -ForegroundColor Gray
    Write-Host "  6. File Explorer usability tweaks & optional Classic Context Menu" -ForegroundColor Gray
    Write-Host ""

    # ------------------------------------------------------------------
    # STEP 1: System Restore Point
    # ------------------------------------------------------------------
    $res = Ask-Consent -Title "1. Create System Restore Point" -Details @(
        "Enables System Protection on your main Windows drive (if disabled).",
        "Creates a restore point named 'GoatOptimizer_Backup' before any tweaks run."
    ) -Warning "Recommended so you can easily revert changes later."

    if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
    if ($res -eq "YES") {
        Write-Host "Creating System Restore Point..." -ForegroundColor Cyan
        try {
            Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
            Checkpoint-Computer -Description "GoatOptimizer_Backup" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
            Write-Host "-> Restore point created successfully." -ForegroundColor Green
        }
        catch {
            Write-Host "-> Could not create restore point (Windows limits creation to once every 24h, or VSS is disabled)." -ForegroundColor Yellow
        }
        Write-Host ""
    }

    # ------------------------------------------------------------------
    # STEP 2: Remove Consumer Bloatware Apps
    # ------------------------------------------------------------------
    $bloatTargets = @(
        "Clipchamp.Clipchamp",
        "Microsoft.BingNews",
        "Microsoft.BingWeather",
        "Microsoft.BingSearch",
        "Microsoft.BingFinance",
        "Microsoft.BingSports",
        "Microsoft.MicrosoftSolitaireCollection",
        "Microsoft.GetHelp",
        "Microsoft.Getstarted",
        "Microsoft.People",
        "Microsoft.WindowsFeedbackHub",
        "Microsoft.MixedReality.Portal",
        "Microsoft.549981C3F5F10", # Cortana
        "Microsoft.SkypeApp",
        "Microsoft.YourPhone"
    )

    Write-Host "Scanning installed apps..." -ForegroundColor DarkGray
    $foundBloat = @()
    foreach ($app in $bloatTargets) {
        $pkg = Get-AppxPackage -Name $app -ErrorAction SilentlyContinue
        if ($pkg) {
            $foundBloat += $pkg.Name
        }
    }

    if ($foundBloat.Count -eq 0) {
        Write-Host "------------------------------------------------------------" -ForegroundColor DarkGray
        Write-Host "[STEP] 2. Remove Pre-installed Consumer Bloatware" -ForegroundColor Cyan
        Write-Host "-> None of the targeted bloatware apps were found on this PC. Skipping." -ForegroundColor Green
        Write-Host ""
    }
    else {
        $bloatDetails = @("The following installed apps were detected and will be uninstalled:")
        foreach ($name in $foundBloat) {
            $bloatDetails += "  * $name"
        }
        $bloatDetails += "Core apps (Microsoft Store, Calculator, Photos, Edge WebView2) will NOT be touched."

        $res = Ask-Consent -Title "2. Remove Pre-installed Consumer Bloatware" -Details $bloatDetails
        if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
        if ($res -eq "YES") {
            foreach ($app in $foundBloat) {
                Write-Host "  Removing $app..." -ForegroundColor Gray
                Get-AppxPackage -Name $app -AllUsers -ErrorAction SilentlyContinue | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
                Get-AppxPackage -Name $app -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
                Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $app } | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
            }
            Write-Host "-> Selected bloatware apps removed." -ForegroundColor Green
            Write-Host ""
        }
    }

    # ------------------------------------------------------------------
    # STEP 3: Xbox & Gaming Apps (Separate Prompt)
    # ------------------------------------------------------------------
    $xboxTargets = @(
        "Microsoft.XboxApp",
        "Microsoft.GamingApp",
        "Microsoft.XboxGamingOverlay",
        "Microsoft.XboxSpeechToTextOverlay",
        "Microsoft.Xbox.TCUI"
    )

    $foundXbox = @()
    foreach ($app in $xboxTargets) {
        $pkg = Get-AppxPackage -Name $app -ErrorAction SilentlyContinue
        if ($pkg) { $foundXbox += $pkg.Name }
    }

    if ($foundXbox.Count -gt 0) {
        $xboxDetails = @("Uninstalls Xbox & Game Bar packages found on this PC:")
        foreach ($name in $foundXbox) { $xboxDetails += "  * $name" }

        $res = Ask-Consent -Title "3. Remove Xbox & Gaming Overlay Apps" -Details $xboxDetails -Warning "SKIP THIS if you play PC games, use Xbox Game Pass, or use Xbox Game Bar (Win+G)!"
        if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
        if ($res -eq "YES") {
            foreach ($app in $foundXbox) {
                Write-Host "  Removing $app..." -ForegroundColor Gray
                Get-AppxPackage -Name $app -AllUsers -ErrorAction SilentlyContinue | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
                Get-AppxPackage -Name $app -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
                Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $app } | Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
            }
            Write-Host "-> Xbox packages removed." -ForegroundColor Green
            Write-Host ""
        }
    }

    # ------------------------------------------------------------------
    # STEP 4: Telemetry, Ads & Tracking
    # ------------------------------------------------------------------
    $res = Ask-Consent -Title "4. Disable Telemetry, Ads & Tracking" -Details @(
        "Turns off Windows Advertising ID and Tailored Experiences.",
        "Reduces Windows telemetry collection and stops DiagTrack / dmwappushservice.",
        "Disables Start Menu app suggestions, lock screen tips, and Windows Consumer Features.",
        "Stops Windows Update P2P bandwidth sharing (Delivery Optimization set to HTTP only)."
    )

    if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
    if ($res -eq "YES") {
        Write-Host "Applying privacy & telemetry tweaks..." -ForegroundColor Cyan

        # Advertising ID & Tailored Experiences
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0

        # Telemetry policy & services
        Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" -Name "AllowTelemetry" -Value 0
        foreach ($svc in @("DiagTrack", "dmwappushservice")) {
            Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
            Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
        }

        # Disable Start/Lockscreen Content Delivery ads
        $cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        foreach ($key in @(
            "SubscribedContent-338388Enabled",
            "SubscribedContent-338389Enabled",
            "SubscribedContent-338393Enabled",
            "SubscribedContent-353694Enabled",
            "SubscribedContent-353696Enabled",
            "SubscribedContent-353698Enabled",
            "SystemPaneSuggestionsEnabled",
            "SoftLandingEnabled"
        )) {
            Set-RegValue -Path $cdm -Name $key -Value 0
        }

        # Disable Cloud Consumer Features (prevents auto-installing promo apps)
        Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Value 1

        # Delivery Optimization (disable P2P upload sharing)
        Set-RegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config" -Name "DODownloadMode" -Value 0

        Write-Host "-> Telemetry & ad settings applied." -ForegroundColor Green
        Write-Host ""
    }

    # ------------------------------------------------------------------
    # STEP 5: Taskbar & Start Menu Cleanup
    # ------------------------------------------------------------------
    $res = Ask-Consent -Title "5. Clean Up Taskbar & Start Menu" -Details @(
        "Disables Bing web search results inside the Windows Start Menu.",
        "Hides the Taskbar Widgets / News & Interests feed.",
        "Hides the Task View button and Copilot taskbar button (if present)."
    )

    if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
    if ($res -eq "YES") {
        Write-Host "Cleaning up Taskbar & Start Menu..." -ForegroundColor Cyan

        # Disable Bing Web Search in Start Menu
        Set-RegValue -Path "HKCU:\Software\Policies\Microsoft\Windows\Explorer" -Name "DisableSearchBoxSuggestions" -Value 1
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" -Name "BingSearchEnabled" -Value 0

        # Hide Task View & Widgets/News
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "ShowTaskViewButton" -Value 0
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "TaskbarDa" -Value 0
        Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" -Name "AllowNewsAndInterests" -Value 0

        # Disable Copilot button
        Set-RegValue -Path "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot" -Name "TurnOffWindowsCopilot" -Value 1
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "ShowCopilotButton" -Value 0

        Write-Host "-> Taskbar & Start Menu cleaned up." -ForegroundColor Green
        Write-Host ""
    }

    # ------------------------------------------------------------------
    # STEP 6: File Explorer Tweaks
    # ------------------------------------------------------------------
    $res = Ask-Consent -Title "6. File Explorer Usability Tweaks" -Details @(
        "Shows file name extensions (e.g., .txt, .exe, .png) in File Explorer.",
        "Sets File Explorer to open directly to 'This PC' instead of Quick Access/Home."
    )

    if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
    if ($res -eq "YES") {
        Write-Host "Applying File Explorer tweaks..." -ForegroundColor Cyan
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "HideFileExt" -Value 0
        Set-RegValue -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "LaunchTo" -Value 1
        Write-Host "-> File Explorer tweaks applied." -ForegroundColor Green
        Write-Host ""
    }

    # ------------------------------------------------------------------
    # STEP 7: Classic Context Menu (Windows 11)
    # ------------------------------------------------------------------
    $osBuild = [System.Environment]::OSVersion.Version.Build
    if ($osBuild -ge 22000) {
        $res = Ask-Consent -Title "7. Enable Classic Full Right-Click Menu (Windows 11)" -Details @(
            "Restores the full classic Windows 10 right-click context menu in File Explorer.",
            "Eliminates the extra click on 'Show more options'."
        ) -Warning "Requires restarting File Explorer to take effect."

        if ($res -eq "QUIT") { Write-Host "Exited by user." -ForegroundColor Yellow; return }
        if ($res -eq "YES") {
            Write-Host "Enabling classic context menu..." -ForegroundColor Cyan
            Set-RegValue -Path "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" -Name "(Default)" -Value "" -Type "String"
            Write-Host "-> Classic context menu enabled." -ForegroundColor Green
            Write-Host ""
        }
    }

    # ------------------------------------------------------------------
    # STEP 8: Restart Windows Explorer
    # ------------------------------------------------------------------
    $res = Ask-Consent -Title "Final Step: Restart Windows Explorer" -Details @(
        "Restarts explorer.exe briefly so Taskbar and File Explorer changes apply right away.",
        "Your taskbar and open File Explorer windows will blink and reopen."
    )

    if ($res -eq "YES") {
        Write-Host "Restarting Explorer..." -ForegroundColor Cyan
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
        Start-Process explorer.exe
        Write-Host "-> Explorer restarted." -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host "  GoatOptimizer finished! A PC reboot is recommended for" -ForegroundColor White
    Write-Host "  all service and policy changes to take full effect." -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Green
    Write-Host ""
}

Invoke-GoatOptimizer