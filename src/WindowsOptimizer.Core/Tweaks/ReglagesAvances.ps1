# Reglages avances + expert : cases decochees par defaut, confirmation,
# sauvegarde des valeurs d'origine, restauration complete.
# Rien ici ne touche Defender, VBS, SmartScreen, mitigations, Secure Boot,
# fichier d'echange, HPET, overclock ou voltages.

$script:CheminGraphicsDrivers = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
$script:CheminPriorityControl = 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl'
$script:CheminDwm = 'HKLM:\SOFTWARE\Microsoft\Windows\Dwm'
$script:CheminSystemProfile = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
$script:CheminPowerThrottling = 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling'
$script:CheminKernel = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
$script:CheminDataCollection = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection'

function Get-ValeurHags {
    return (Get-ValeurRegistre -Chemin $script:CheminGraphicsDrivers -Nom 'HwSchMode')
}
function Set-Hags {
    param([bool]$Activer)
    Sauvegarder-Original -Cle 'Hags' -Valeur @{
        HwSchMode = Get-PhotoRegistre -Chemin $script:CheminGraphicsDrivers -Nom 'HwSchMode'
    }
    $v = 1; if ($Activer) { $v = 2 }
    Set-ValeurRegistre -Chemin $script:CheminGraphicsDrivers -Nom 'HwSchMode' -Valeur $v -Type 'DWord'
}

function Set-PlanUltime {
    $actuel = Get-PlanActuel
    Sauvegarder-Original -Cle 'PlanAlimentation' -Valeur @{ Guid = $actuel }
    Set-Plan -Guid $script:GuidUltime
}
function Test-PlanUltime {
    if ((Get-PlanActuel) -eq $script:GuidUltime) { return $true }
    $sortie = & powercfg /getactivescheme 2>$null
    if ($null -eq $sortie) { return $false }
    return (($sortie -join ' ') -match 'Performances optimales|Ultimate Performance')
}

function Set-EffetsVisuelsPerformances {
    Sauvegarder-Original -Cle 'EffetsVisuels' -Valeur @{
        VisualFXSetting = Get-PhotoRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Nom 'VisualFXSetting'
        UserPreferencesMask = Get-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'UserPreferencesMask'
        FontSmoothing = Get-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothing'
        FontSmoothingType = Get-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothingType'
        TaskbarAnimations = Get-PhotoRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Nom 'TaskbarAnimations'
    }
    Set-ValeurRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Nom 'VisualFXSetting' -Valeur 2 -Type 'DWord'
    # Masque performances, lissage des polices garde (FontSmoothing=2, type 2).
    Set-ValeurRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'UserPreferencesMask' -Valeur ([byte[]]@(0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -Type 'Binary'
    Set-ValeurRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothing' -Valeur '2' -Type 'String'
    Set-ValeurRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothingType' -Valeur 2 -Type 'DWord'
    Set-ValeurRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Nom 'TaskbarAnimations' -Valeur 0 -Type 'DWord'
}
function Test-EffetsVisuelsPerformances {
    return ((Get-ValeurRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Nom 'VisualFXSetting') -eq 2)
}

# ----- powercfg : lire/ecrire une valeur AC/DC d'un reglage du plan -----
function Get-ValeurPowerCfg {
    param([string]$Plan, [string]$SousGroupe, [string]$Reglage)
    $sortie = & powercfg /query $Plan $SousGroupe $Reglage 2>$null
    if ($LASTEXITCODE -ne 0 -or $null -eq $sortie) { return $null }
    $hex = @()
    foreach ($ligne in $sortie) {
        if ($ligne -match '0x([0-9a-fA-F]+)') { $hex += [Convert]::ToInt32($Matches[1], 16) }
    }
    if ($hex.Count -lt 2) { return $null }
    return @{ AC = $hex[$hex.Count - 2]; DC = $hex[$hex.Count - 1] }
}
function Set-ValeurPowerCfg {
    param([string]$Plan, [string]$SousGroupe, [string]$Reglage, [int]$AC, [int]$DC)
    & powercfg /setacvalueindex $Plan $SousGroupe $Reglage $AC 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg a refuse la valeur secteur ($Reglage)." }
    & powercfg /setdcvalueindex $Plan $SousGroupe $Reglage $DC 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "powercfg a refuse la valeur batterie ($Reglage)." }
}

$script:SousGroupeUsb = '2a737441-1930-4402-8d77-b2bebba308a3'
$script:ReglageUsbSuspend = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
$script:SousGroupePcie = '501a4d13-42af-4429-9fd1-a8218c268e20'
$script:ReglagePcieAspm = 'ee12f906-d277-404b-b6da-e5fa1a576df5'
$script:SousGroupeCpu = '54533251-82be-4824-96c1-47b60b740d00'
$script:ReglageCpMinCores = 'ea062031-0e34-4ff1-9b6d-eb1059334028'

function Set-UsbPcieSansEconomie {
    $plan = Get-PlanActuel
    if ([string]::IsNullOrEmpty($plan)) { throw 'Plan actuel inconnu, je ne touche a rien.' }
    $usb = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeUsb -Reglage $script:ReglageUsbSuspend
    $pcie = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupePcie -Reglage $script:ReglagePcieAspm
    if ($null -eq $usb -or $null -eq $pcie) {
        throw "Impossible de lire les valeurs d'origine USB/PCIe, je ne touche a rien."
    }
    Sauvegarder-Original -Cle 'UsbPcie' -Valeur @{
        GuidPlan = $plan; UsbAC = $usb.AC; UsbDC = $usb.DC; PcieAC = $pcie.AC; PcieDC = $pcie.DC
    }
    Set-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeUsb -Reglage $script:ReglageUsbSuspend -AC 0 -DC 0
    Set-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupePcie -Reglage $script:ReglagePcieAspm -AC 0 -DC 0
    & powercfg /setactive $plan 2>$null | Out-Null
}
function Get-EtatUsbPcie {
    $plan = Get-PlanActuel
    if ([string]::IsNullOrEmpty($plan)) { return 'Actuellement : inconnu' }
    $usb = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeUsb -Reglage $script:ReglageUsbSuspend
    $pcie = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupePcie -Reglage $script:ReglagePcieAspm
    if ($null -eq $usb -or $null -eq $pcie) { return 'Actuellement : inconnu' }
    if ($usb.AC -eq 0 -and $pcie.AC -eq 0) { return 'Actuellement : economie USB et PCIe desactivee (secteur)' }
    return "Actuellement : USB=$($usb.AC), PCIe=$($pcie.AC) sur secteur (0 = desactive)"
}

function Set-PrioriteWin32 {
    Sauvegarder-Original -Cle 'PrioriteWin32' -Valeur @{
        Win32PrioritySeparation = Get-PhotoRegistre -Chemin $script:CheminPriorityControl -Nom 'Win32PrioritySeparation'
    }
    Set-ValeurRegistre -Chemin $script:CheminPriorityControl -Nom 'Win32PrioritySeparation' -Valeur 40 -Type 'DWord'
}

function Set-MpoDesactive {
    Sauvegarder-Original -Cle 'Mpo' -Valeur @{
        OverlayTestMode = Get-PhotoRegistre -Chemin $script:CheminDwm -Nom 'OverlayTestMode'
    }
    Set-ValeurRegistre -Chemin $script:CheminDwm -Nom 'OverlayTestMode' -Valeur 5 -Type 'DWord'
}

function Find-FortniteExe {
    $candidats = @()
    try {
        $dossierManifestes = Join-Path $env:ProgramData 'Epic\EpicGamesLauncher\Data\Manifests'
        if (Test-Path -Path $dossierManifestes) {
            foreach ($f in (Get-ChildItem -Path $dossierManifestes -Filter '*.item' -ErrorAction SilentlyContinue)) {
                try {
                    $m = Get-Content -Path $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                    if ($m.InstallLocation) {
                        $candidats += (Join-Path $m.InstallLocation 'FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe')
                        $candidats += (Join-Path $m.InstallLocation 'FortniteClient-Win64-Shipping.exe')
                    }
                } catch { }
            }
        }
    } catch { }
    foreach ($base in @('C:\Program Files\Epic Games\Fortnite', 'D:\Epic Games\Fortnite',
            'C:\Epic Games\Fortnite', (Join-Path $env:ProgramFiles 'Epic Games\Fortnite'))) {
        if ($base) { $candidats += (Join-Path $base 'FortniteGame\Binaries\Win64\FortniteClient-Win64-Shipping.exe') }
    }
    foreach ($c in $candidats) {
        if ($c -and (Test-Path -Path $c)) { return $c }
    }
    return $null
}

function Set-PowerThrottlingFortnite {
    $exe = Find-FortniteExe
    if ([string]::IsNullOrEmpty($exe)) {
        throw "Fortnite introuvable sur ce PC (manifestes Epic et chemins courants verifies). Rien n'a ete invente ni change."
    }
    Sauvegarder-Original -Cle 'PowerThrottlingFortnite' -Valeur @{ CheminExe = $exe }
    $sortie = & powercfg /powerthrottling set /path $exe /state disable 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "powercfg /powerthrottling a echoue : $($sortie -join ' ')"
    }
    return $exe
}

# ---------- Expert : registre interface ----------
$script:ExpertRegistre = @{
    'expert-animations' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'TaskbarAnimations'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Control Panel\Desktop'; Nom = 'DragFullWindows'; Valeur = '0'; Type = 'String' }
    )
    'expert-delai-menus' = @(
        @{ Chemin = 'HKCU:\Control Panel\Desktop'; Nom = 'MenuShowDelay'; Valeur = '0'; Type = 'String' }
    )
    'expert-delai-demarrage' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; Nom = 'StartupDelayInMSec'; Valeur = 0; Type = 'DWord' }
    )
    'expert-widgets' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'TaskbarDa'; Valeur = 0; Type = 'DWord' }
    )
    'expert-copilot' = @(
        @{ Chemin = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'; Nom = 'TurnOffWindowsCopilot'; Valeur = 1; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'ShowCopilotButton'; Valeur = 0; Type = 'DWord' }
    )
    'expert-recherche' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Nom = 'IsDynamicSearchBoxEnabled'; Valeur = 0; Type = 'DWord' }
    )
    'expert-overlay-gamebar' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\GameBar'; Nom = 'UseNexusForGameBarEnabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\GameBar'; Nom = 'ShowStartupPanel'; Valeur = 0; Type = 'DWord' }
    )
    'expert-network-throttling' = @(
        @{ Chemin = $script:CheminSystemProfile; Nom = 'NetworkThrottlingIndex'; Valeur = 4294967295; Type = 'DWord' }
    )
    'expert-mmcss' = @(
        @{ Chemin = $script:CheminSystemProfile; Nom = 'SystemResponsiveness'; Valeur = 10; Type = 'DWord' }
    )
    'expert-power-throttling-global' = @(
        @{ Chemin = $script:CheminPowerThrottling; Nom = 'PowerThrottlingOff'; Valeur = 1; Type = 'DWord' }
    )
    'expert-timer-global' = @(
        @{ Chemin = $script:CheminKernel; Nom = 'GlobalTimerResolutionRequests'; Valeur = 1; Type = 'DWord' }
    )
    'expert-telemetrie-reduite' = @(
        @{ Chemin = $script:CheminDataCollection; Nom = 'AllowTelemetry'; Valeur = 0; Type = 'DWord' }
    )
    'expert-arriere-plan-apps' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'; Nom = 'GlobalUserDisabled'; Valeur = 1; Type = 'DWord' }
    )
    'expert-suggestions-demarrer' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'Start_IrisRecommendations'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'Start_AccountNotifications'; Valeur = 0; Type = 'DWord' }
    )
    'expert-astuces-suggestions' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SubscribedContent-338393Enabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SubscribedContent-353694Enabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SubscribedContent-353696Enabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SystemPaneSuggestionsEnabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SoftLandingEnabled'; Valeur = 0; Type = 'DWord' }
    )
    'expert-ecran-verrouillage-pub' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'RotatingLockScreenOverlayEnabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nom = 'SubscribedContent-338387Enabled'; Valeur = 0; Type = 'DWord' }
    )
    'expert-recherche-web-coupee' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Nom = 'BingSearchEnabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search'; Nom = 'CortanaConsent'; Valeur = 0; Type = 'DWord' }
    )
    'expert-edge-arriere-plan' = @(
        @{ Chemin = 'HKCU:\Software\Policies\Microsoft\Edge'; Nom = 'StartupBoostEnabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Policies\Microsoft\Edge'; Nom = 'BackgroundModeEnabled'; Valeur = 0; Type = 'DWord' }
    )
    'expert-chat-barre-taches' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'TaskbarMn'; Valeur = 0; Type = 'DWord' }
    )
    'expert-explorateur-ce-pc' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'LaunchTo'; Valeur = 1; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'; Nom = 'ShowRecent'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'; Nom = 'ShowFrequent'; Valeur = 0; Type = 'DWord' }
    )
    'expert-animations-fenetres' = @(
        @{ Chemin = 'HKCU:\Control Panel\Desktop\WindowMetrics'; Nom = 'MinAnimate'; Valeur = '0'; Type = 'String' }
    )
    'expert-clavier-reactif' = @(
        @{ Chemin = 'HKCU:\Control Panel\Keyboard'; Nom = 'KeyboardDelay'; Valeur = '0'; Type = 'String' }
        @{ Chemin = 'HKCU:\Control Panel\Keyboard'; Nom = 'KeyboardSpeed'; Valeur = '31'; Type = 'String' }
    )
    'expert-delai-fermeture-apps' = @(
        @{ Chemin = 'HKCU:\Control Panel\Desktop'; Nom = 'WaitToKillAppTimeout'; Valeur = '3000'; Type = 'String' }
        @{ Chemin = 'HKCU:\Control Panel\Desktop'; Nom = 'HungAppTimeout'; Valeur = '3000'; Type = 'String' }
        @{ Chemin = 'HKLM:\SYSTEM\CurrentControlSet\Control'; Nom = 'WaitToKillServiceTimeout'; Valeur = '3000'; Type = 'String' }
    )
    'expert-saisie-telemetrie' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Input\TIPC'; Nom = 'Enabled'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\InputPersonalization'; Nom = 'RestrictImplicitTextCollection'; Valeur = 1; Type = 'DWord' }
        @{ Chemin = 'HKCU:\Software\Microsoft\InputPersonalization'; Nom = 'RestrictImplicitInkCollection'; Valeur = 1; Type = 'DWord' }
    )
    'expert-historique-activite' = @(
        @{ Chemin = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Nom = 'PublishUserActivities'; Valeur = 0; Type = 'DWord' }
        @{ Chemin = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System'; Nom = 'UploadUserActivities'; Valeur = 0; Type = 'DWord' }
    )
    'expert-optimisations-plein-ecran' = @(
        @{ Chemin = 'HKCU:\System\GameConfigStore'; Nom = 'GameDVR_FSEBehaviorMode'; Valeur = 2; Type = 'DWord' }
        @{ Chemin = 'HKCU:\System\GameConfigStore'; Nom = 'GameDVR_HonorUserFSEBehaviorMode'; Valeur = 1; Type = 'DWord' }
    )
    'expert-priorite-jeu-mmcss' = @(
        @{ Chemin = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nom = 'Priority'; Valeur = 8; Type = 'DWord' }
        @{ Chemin = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nom = 'GPU Priority'; Valeur = 8; Type = 'DWord' }
        @{ Chemin = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nom = 'Scheduling Category'; Valeur = 'High'; Type = 'String' }
        @{ Chemin = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nom = 'SFIO Priority'; Valeur = 'High'; Type = 'String' }
    )
    'expert-miniatures-cache' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer'; Nom = 'NoThumbnailCache'; Valeur = 1; Type = 'DWord' }
    )
    'expert-apercu-barre-taches' = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nom = 'ExtendedUIHoverTime'; Valeur = 100; Type = 'DWord' }
    )
}

function Set-ExpertRegistre {
    param([string]$Id)
    if (-not $script:ExpertRegistre.ContainsKey($Id)) { throw "Tweak expert inconnu : $Id" }
    $photos = @{}
    foreach ($r in $script:ExpertRegistre[$Id]) {
        $photos[$r.Chemin + '|' + $r.Nom] = @{
            Chemin = $r.Chemin; Nom = $r.Nom; Type = $r.Type
            Photo = Get-PhotoRegistre -Chemin $r.Chemin -Nom $r.Nom
        }
    }
    Sauvegarder-OriginalFusion -Cle 'ExpertRegistre' -SousValeurs @{ $Id = $photos }
    foreach ($r in $script:ExpertRegistre[$Id]) {
        Set-ValeurRegistre -Chemin $r.Chemin -Nom $r.Nom -Valeur $r.Valeur -Type $r.Type
    }
}

# ---------- Expert : services optionnels ----------
$script:ExpertServices = @{
    'expert-service-sysmain'    = @('SysMain')
    'expert-service-diagtrack'  = @('DiagTrack')
    'expert-service-wsearch'    = @('WSearch')
    'expert-service-xbox'       = @('XblAuthManager', 'XblGameSave', 'XboxNetApiSvc', 'XboxGipSvc')
    'expert-service-spooler'    = @('Spooler')
    'expert-service-bluetooth'  = @('bthserv')
    'expert-service-cartes'     = @('MapsBroker')
    'expert-service-fax'        = @('Fax')
    'expert-service-registre-distant' = @('RemoteRegistry')
    'expert-service-localisation' = @('lfsvc')
    'expert-service-wallet'     = @('WalletService')
    'expert-service-telephone'  = @('PhoneSvc')
    'expert-service-demo'       = @('RetailDemo')
    'expert-service-alljoyn'    = @('AJRouter')
    'expert-service-partage-media' = @('WMPNetworkSvc')
    'expert-service-carte-a-puce' = @('SCardSvr')
    'expert-service-biometrie'  = @('WbioSrvc')
    'expert-service-clavier-tactile' = @('TabletInputService')
    'expert-service-optimisation-livraison' = @('DoSvc')
    'expert-service-serveur-lan' = @('LanmanServer')
}
function Set-ExpertServices {
    param([string]$Id)
    $infos = @{}
    foreach ($nom in $script:ExpertServices[$Id]) {
        $svc = Get-Service -Name $nom -ErrorAction SilentlyContinue
        if ($null -eq $svc) {
            Ecrire-Journal "Service $nom : introuvable sur ce PC, ignore."
            continue
        }
        $infos[$nom] = @{ Demarrage = [string]$svc.StartType; Etat = [string]$svc.Status }
    }
    if ($infos.Count -eq 0) { throw 'Aucun service trouve pour ce reglage.' }
    Sauvegarder-OriginalFusion -Cle 'ExpertServices' -SousValeurs @{ $Id = $infos }
    foreach ($nom in $infos.Keys) {
        Set-Service -Name $nom -StartupType Disabled -ErrorAction Stop
        try { Stop-Service -Name $nom -Force -ErrorAction Stop }
        catch { Ecrire-Journal "Service $nom : demarrage coupe, arret immediat refuse ($($_.Exception.Message)). Il ne repartira pas au prochain demarrage." }
    }
}

# ---------- Expert : taches planifiees telemetrie/CEIP ----------
$script:ExpertTaches = @{
    'expert-taches-telemetrie' = @(
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
        '\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask'
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip'
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
        '\Microsoft\Windows\Autochk\Proxy'
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector'
    )
    'expert-taches-compatibilite' = @(
        '\Microsoft\Windows\Application Experience\StartupAppTask'
        '\Microsoft\Windows\Application Experience\PcaPatchDbTask'
        '\Microsoft\Windows\Application Experience\PcaWallpaperAppDetect'
    )
    'expert-taches-xbox' = @(
        '\Microsoft\XblGameSave\XblGameSaveTask'
        '\Microsoft\XblGameSave\XblGameSaveTaskLogon'
    )
    'expert-taches-office' = @(
        '\Microsoft\Office\OfficeTelemetryAgentLogOn'
        '\Microsoft\Office\OfficeTelemetryAgentFallBack'
    )
}
function Set-ExpertTaches {
    param([string]$Id = 'expert-taches-telemetrie')
    if (-not $script:ExpertTaches.ContainsKey($Id)) { throw "Groupe de taches inconnu : $Id" }
    $infos = @{}
    foreach ($chemin in $script:ExpertTaches[$Id]) {
        $dossier = Split-Path -Parent $chemin
        $nom = Split-Path -Leaf $chemin
        $tache = Get-ScheduledTask -TaskPath ($dossier + '\') -TaskName $nom -ErrorAction SilentlyContinue
        if ($null -eq $tache) { continue }
        $infos[$chemin] = @{ Etat = [string]$tache.State }
    }
    if ($infos.Count -eq 0) { throw 'Aucune tache de ce groupe trouvee sur ce PC.' }
    Sauvegarder-OriginalFusion -Cle 'ExpertTaches' -SousValeurs @{ $Id = $infos }
    foreach ($chemin in $infos.Keys) {
        $dossier = Split-Path -Parent $chemin
        $nom = Split-Path -Leaf $chemin
        Disable-ScheduledTask -TaskPath ($dossier + '\') -TaskName $nom -ErrorAction Stop | Out-Null
        Ecrire-Journal "Tache desactivee : $chemin"
    }
}

# ---------- Expert : debloat optionnel (utilisateur actuel) ----------
$script:ExpertDebloat = @{
    'expert-debloat-clipchamp' = 'Clipchamp.Clipchamp'
    'expert-debloat-solitaire' = 'Microsoft.MicrosoftSolitaireCollection'
    'expert-debloat-phonelink' = 'Microsoft.YourPhone'
    'expert-debloat-cortana'   = 'Microsoft.549981C3F5F10'
    'expert-debloat-teams'     = 'MicrosoftTeams'
    'expert-debloat-xbox'      = 'Microsoft.GamingApp'
    'expert-debloat-actualites' = 'Microsoft.BingNews'
    'expert-debloat-meteo'     = 'Microsoft.BingWeather'
    'expert-debloat-courrier'  = 'microsoft.windowscommunicationsapps'
    'expert-debloat-aide'      = 'Microsoft.GetHelp'
    'expert-debloat-conseils'  = 'Microsoft.Getstarted'
    'expert-debloat-feedback'  = 'Microsoft.WindowsFeedbackHub'
    'expert-debloat-cartes'    = 'Microsoft.WindowsMaps'
    'expert-debloat-films'     = 'Microsoft.ZuneVideo'
    'expert-debloat-office'    = 'Microsoft.MicrosoftOfficeHub'
    'expert-debloat-skype'     = 'Microsoft.SkypeApp'
    'expert-debloat-todo'      = 'Microsoft.Todos'
    'expert-debloat-powerautomate' = 'Microsoft.PowerAutomateDesktop'
    'expert-debloat-personnes' = 'Microsoft.People'
}
function Set-ExpertDebloat {
    param([string]$Id)
    $motif = $script:ExpertDebloat[$Id]
    $paquets = @(Get-AppxPackage -Name $motif -ErrorAction SilentlyContinue)
    if ($Id -eq 'expert-debloat-teams' -and $paquets.Count -eq 0) {
        $paquets = @(Get-AppxPackage -Name 'MSTeams' -ErrorAction SilentlyContinue)
    }
    if ($paquets.Count -eq 0) { throw "Application introuvable pour ton compte ($motif). Rien a enlever." }
    $infos = @()
    foreach ($p in $paquets) {
        $infos += @{ Nom = $p.Name; NomComplet = $p.PackageFullName; Dossier = $p.InstallLocation }
    }
    Sauvegarder-OriginalFusion -Cle 'ExpertDebloat' -SousValeurs @{ $Id = @{ Paquets = $infos } }
    foreach ($p in $paquets) {
        Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop
        Ecrire-Journal "Application enlevee pour ton compte : $($p.Name). Reinstallable depuis le Microsoft Store."
    }
}

# ---------- Expert : reseau ----------
function Set-ExpertNagle {
    $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue |
        Where-Object { $_.Status -eq 'Up' -and $_.InterfaceGuid })
    if ($cartes.Count -eq 0) { throw 'Aucune carte reseau active trouvee.' }
    $infos = @{}
    foreach ($carte in $cartes) {
        $guid = $carte.InterfaceGuid.ToString()
        if (-not $guid.StartsWith('{')) { $guid = '{' + $guid + '}' }
        $chemin = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $guid
        $infos[$guid] = @{
            Chemin = $chemin; Carte = $carte.Name
            TcpAckFrequency = Get-PhotoRegistre -Chemin $chemin -Nom 'TcpAckFrequency'
            TCPNoDelay = Get-PhotoRegistre -Chemin $chemin -Nom 'TCPNoDelay'
            TcpDelAckTicks = Get-PhotoRegistre -Chemin $chemin -Nom 'TcpDelAckTicks'
        }
    }
    Sauvegarder-OriginalFusion -Cle 'ExpertReseau' -SousValeurs @{ Nagle = $infos }
    foreach ($guid in $infos.Keys) {
        $chemin = $infos[$guid].Chemin
        Set-ValeurRegistre -Chemin $chemin -Nom 'TcpAckFrequency' -Valeur 1 -Type 'DWord'
        Set-ValeurRegistre -Chemin $chemin -Nom 'TCPNoDelay' -Valeur 1 -Type 'DWord'
        Set-ValeurRegistre -Chemin $chemin -Nom 'TcpDelAckTicks' -Valeur 0 -Type 'DWord'
        Ecrire-Journal "Nagle regle sur la carte $($infos[$guid].Carte) : TcpAckFrequency=1, TCPNoDelay=1, TcpDelAckTicks=0. Effet faible, a tester. Redemarrage conseille."
    }
}
function Set-ExpertEconomieCarteReseau {
    $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
    if ($cartes.Count -eq 0) { throw 'Aucune carte reseau active trouvee.' }
    if (-not (Get-Command Disable-NetAdapterPowerManagement -ErrorAction SilentlyContinue)) {
        throw "Windows ne donne pas la commande d'economie d'energie des cartes reseau sur ce PC."
    }
    $noms = @($cartes | ForEach-Object { $_.Name })
    Sauvegarder-OriginalFusion -Cle 'ExpertReseau' -SousValeurs @{ EconomieCarte = @{ Cartes = $noms } }
    foreach ($nom in $noms) {
        Disable-NetAdapterPowerManagement -Name $nom -ErrorAction Stop
        Ecrire-Journal "Economie d'energie coupee pour la carte $nom."
    }
}
function Set-ExpertDns {
    param([string]$Fournisseur)
    $serveurs = @('1.1.1.1', '1.0.0.1')
    if ($Fournisseur -eq 'Google') { $serveurs = @('8.8.8.8', '8.8.4.4') }
    $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
    if ($cartes.Count -eq 0) { throw 'Aucune carte reseau active trouvee.' }
    $infos = @{}
    foreach ($carte in $cartes) {
        $dns = Get-DnsClientServerAddress -InterfaceIndex $carte.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
        $anciens = @()
        if ($null -ne $dns -and $null -ne $dns.ServerAddresses) { $anciens = @($dns.ServerAddresses) }
        $infos[[string]$carte.InterfaceIndex] = @{ Carte = $carte.Name; Serveurs = $anciens }
    }
    Sauvegarder-OriginalFusion -Cle 'ExpertReseau' -SousValeurs @{ Dns = $infos }
    foreach ($carte in $cartes) {
        Set-DnsClientServerAddress -InterfaceIndex $carte.InterfaceIndex -ServerAddresses $serveurs -ErrorAction Stop
        Ecrire-Journal "DNS $Fournisseur mis sur la carte $($carte.Name) : $($serveurs -join ', ')."
    }
    try { Clear-DnsClientCache -ErrorAction SilentlyContinue } catch { }
}

# ---------- Expert : memoire ----------
function Set-ExpertCompressionMemoire {
    $avant = $null
    try { $avant = [bool](Get-MMAgent).MemoryCompression } catch { }
    Sauvegarder-OriginalFusion -Cle 'ExpertMemoire' -SousValeurs @{
        Compression = @{ ActiveeAvant = $avant }
    }
    Disable-MMAgent -MemoryCompression -ErrorAction Stop
    Ecrire-Journal 'Compression memoire desactivee. Redemarre le PC. Si ton PC a peu de RAM, ca peut etre pire : teste et remets comme avant si besoin.'
}
function Invoke-PurgeStandby {
    # Une seule fois, rien a restaurer. Si Windows refuse, on le dit.
    try {
        if (-not ('WindowsOptimizer.MemoireNative' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
namespace WindowsOptimizer {
    public static class MemoireNative {
        [DllImport("ntdll.dll")]
        public static extern int NtSetSystemInformation(int classe, ref int commande, int taille);
        [DllImport("ntdll.dll")]
        public static extern int RtlAdjustPrivilege(int privilege, bool activer, bool thread, out bool avant);
    }
}
"@
        }
        $avant = $false
        [void][WindowsOptimizer.MemoireNative]::RtlAdjustPrivilege(13, $true, $false, [ref]$avant)
        $commande = 4
        $resultat = [WindowsOptimizer.MemoireNative]::NtSetSystemInformation(80, [ref]$commande, 4)
        if ($resultat -ne 0) { throw "Windows a refuse (code $resultat). Lance l'appli en admin pour essayer." }
        Ecrire-Journal 'Memoire standby purgee une fois. Windows la remplira a nouveau tout seul, c''est normal.'
    } catch {
        throw "Purge standby impossible proprement ici : $($_.Exception.Message)"
    }
}

# ---------- Expert : CPU / alimentation ----------
function Set-ExpertCoreParking {
    $plan = Get-PlanActuel
    if ([string]::IsNullOrEmpty($plan)) { throw 'Plan actuel inconnu, je ne touche a rien.' }
    $avant = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeCpu -Reglage $script:ReglageCpMinCores
    if ($null -eq $avant) { throw "Impossible de lire le reglage d'origine des coeurs, je ne touche a rien." }
    Sauvegarder-OriginalFusion -Cle 'ExpertCpu' -SousValeurs @{
        CoreParking = @{ GuidPlan = $plan; AC = $avant.AC; DC = $avant.DC }
    }
    Set-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeCpu -Reglage $script:ReglageCpMinCores -AC 100 -DC 100
    & powercfg /setactive $plan 2>$null | Out-Null
    Ecrire-Journal 'Coeurs minimums a 100 %. Attention : empecher les coeurs de dormir peut faire perdre du Turbo et des FPS. Teste, et remets comme avant si c''est pire.'
}


# ---------- Etat actuel des reglages expert (lecture seule) ----------
function Test-ServiceDesactive {
    param([string]$Nom)
    $svc = Get-Service -Name $Nom -ErrorAction SilentlyContinue
    if ($null -eq $svc) { return $null }
    return ([string]$svc.StartType -eq 'Disabled')
}

function Test-ExpertRegistreApplique {
    param([string]$Id)
    if (-not $script:ExpertRegistre.ContainsKey($Id)) { return $null }
    foreach ($r in $script:ExpertRegistre[$Id]) {
        $actuel = Get-ValeurRegistre -Chemin $r.Chemin -Nom $r.Nom
        if ($null -eq $actuel) { return $false }
        if ($Id -eq 'expert-network-throttling' -and
            ([string]$actuel -eq '-1' -or [string]$actuel -eq '4294967295')) { continue }
        if ([string]$actuel -ne [string]$r.Valeur) { return $false }
    }
    return $true
}

function Test-ExpertServicesApplique {
    param([string]$Id)
    if (-not $script:ExpertServices.ContainsKey($Id)) { return $null }
    $trouves = 0
    $desactives = 0
    foreach ($nom in $script:ExpertServices[$Id]) {
        $etat = Test-ServiceDesactive -Nom $nom
        if ($null -eq $etat) { continue }
        $trouves++
        if ($etat) { $desactives++ }
    }
    if ($trouves -eq 0) { return $null }
    if ($desactives -eq $trouves) { return $true }
    if ($desactives -eq 0) { return $false }
    return 'partiel'
}

function Test-ExpertNagleApplique {
    $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue |
        Where-Object { $_.Status -eq 'Up' -and $_.InterfaceGuid })
    if ($cartes.Count -eq 0) { return $null }
    $bonnes = 0
    foreach ($carte in $cartes) {
        $guid = $carte.InterfaceGuid.ToString()
        if (-not $guid.StartsWith('{')) { $guid = '{' + $guid + '}' }
        $chemin = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\' + $guid
        $ack = Get-ValeurRegistre -Chemin $chemin -Nom 'TcpAckFrequency'
        $delay = Get-ValeurRegistre -Chemin $chemin -Nom 'TCPNoDelay'
        if ($ack -eq 1 -and $delay -eq 1) { $bonnes++ }
    }
    if ($bonnes -eq $cartes.Count) { return $true }
    if ($bonnes -eq 0) { return $false }
    return 'partiel'
}

function Format-EtatApplique {
    param($Etat, [string]$Detail = '')
    $texte = 'Etat actuel : inconnu'
    if ($Etat -eq $true) { $texte = 'Etat actuel : deja applique' }
    elseif ($Etat -eq $false) { $texte = 'Etat actuel : pas applique' }
    elseif ([string]$Etat -eq 'partiel') { $texte = 'Etat actuel : partiellement applique' }
    if (-not [string]::IsNullOrWhiteSpace($Detail)) { $texte += " ($Detail)" }
    return $texte
}

function Get-EtatExpert {
    param([string]$Id)
    try {
        if ($script:ExpertRegistre.ContainsKey($Id)) {
            return Format-EtatApplique -Etat (Test-ExpertRegistreApplique -Id $Id)
        }
        if ($script:ExpertServices.ContainsKey($Id)) {
            return Format-EtatApplique -Etat (Test-ExpertServicesApplique -Id $Id)
        }
        if ($script:ExpertDebloat.ContainsKey($Id)) {
            $motif = $script:ExpertDebloat[$Id]
            $paquets = @(Get-AppxPackage -Name $motif -ErrorAction SilentlyContinue)
            if ($Id -eq 'expert-debloat-teams' -and $paquets.Count -eq 0) {
                $paquets = @(Get-AppxPackage -Name 'MSTeams' -ErrorAction SilentlyContinue)
            }
            if ($paquets.Count -eq 0) { return 'Etat actuel : deja applique (application absente pour ton compte)' }
            return 'Etat actuel : pas applique (application encore presente)'
        }
        switch ($Id) {
            { $_ -like 'expert-taches-*' } {
                $trouvees = 0; $desactivees = 0
                foreach ($chemin in $script:ExpertTaches[$Id]) {
                    $dossier = Split-Path -Parent $chemin
                    $nom = Split-Path -Leaf $chemin
                    $tache = Get-ScheduledTask -TaskPath ($dossier + '\') -TaskName $nom -ErrorAction SilentlyContinue
                    if ($null -eq $tache) { continue }
                    $trouvees++
                    if ([string]$tache.State -eq 'Disabled') { $desactivees++ }
                }
                if ($trouvees -eq 0) { return 'Etat actuel : inconnu (aucune tache trouvee)' }
                if ($desactivees -eq $trouvees) { return 'Etat actuel : deja applique' }
                if ($desactivees -eq 0) { return 'Etat actuel : pas applique' }
                return "Etat actuel : partiellement applique ($desactivees/$trouvees taches)"
            }
            'expert-nagle' {
                return Format-EtatApplique -Etat (Test-ExpertNagleApplique) -Detail 'TcpAckFrequency=1 et TCPNoDelay=1'
            }
            'expert-economie-carte' {
                if (-not (Get-Command Get-NetAdapterPowerManagement -ErrorAction SilentlyContinue)) {
                    return 'Etat actuel : inconnu'
                }
                $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
                if ($cartes.Count -eq 0) { return 'Etat actuel : inconnu (aucune carte active)' }
                $bonnes = 0; $lues = 0
                foreach ($carte in $cartes) {
                    $pm = Get-NetAdapterPowerManagement -Name $carte.Name -ErrorAction SilentlyContinue
                    if ($null -eq $pm) { continue }
                    $propriete = $pm.PSObject.Properties['AllowComputerToTurnOffDevice']
                    if ($null -eq $propriete) { continue }
                    $lues++
                    if ([string]$propriete.Value -eq 'Disabled') { $bonnes++ }
                }
                if ($lues -eq 0) { return 'Etat actuel : inconnu' }
                if ($bonnes -eq $lues) { return 'Etat actuel : deja applique' }
                if ($bonnes -eq 0) { return 'Etat actuel : pas applique' }
                return 'Etat actuel : partiellement applique'
            }
            { $_ -in @('expert-dns-cloudflare', 'expert-dns-google') } {
                $premier = '1.1.1.1'
                if ($Id -eq 'expert-dns-google') { $premier = '8.8.8.8' }
                $cartes = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })
                if ($cartes.Count -eq 0) { return 'Etat actuel : inconnu (aucune carte active)' }
                $bonnes = 0
                foreach ($carte in $cartes) {
                    $dns = Get-DnsClientServerAddress -InterfaceIndex $carte.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
                    if ($null -ne $dns -and @($dns.ServerAddresses).Count -gt 0 -and
                        [string]@($dns.ServerAddresses)[0] -eq $premier) { $bonnes++ }
                }
                if ($bonnes -eq $cartes.Count) { return 'Etat actuel : deja applique' }
                if ($bonnes -eq 0) { return 'Etat actuel : pas applique' }
                return 'Etat actuel : partiellement applique'
            }
            'expert-compression-memoire' {
                $active = [bool](Get-MMAgent).MemoryCompression
                if ($active) { return 'Etat actuel : pas applique (compression active)' }
                return 'Etat actuel : deja applique (compression coupee)'
            }
            'expert-purge-standby' {
                return 'Etat actuel : inconnu (action ponctuelle, rien a verifier)'
            }
            'expert-core-parking' {
                $plan = Get-PlanActuel
                if ([string]::IsNullOrEmpty($plan)) { return 'Etat actuel : inconnu' }
                $valeur = Get-ValeurPowerCfg -Plan $plan -SousGroupe $script:SousGroupeCpu -Reglage $script:ReglageCpMinCores
                if ($null -eq $valeur) { return 'Etat actuel : inconnu' }
                if ($valeur.AC -eq 100) { return 'Etat actuel : deja applique (coeurs minimums 100 % sur secteur)' }
                return "Etat actuel : pas applique (coeurs minimums $($valeur.AC) % sur secteur)"
            }
            default { return 'Etat actuel : inconnu' }
        }
    } catch {
        return 'Etat actuel : inconnu'
    }
}

# ---------- Restauration des cles avancees/expert ----------
function Restore-CleAvancee {
    param([string]$Cle, $Valeur)
    switch ($Cle) {
        'Hags' {
            Set-PhotoRegistre -Chemin $script:CheminGraphicsDrivers -Nom 'HwSchMode' -Photo $Valeur['HwSchMode'] -Type 'DWord'
        }
        'EffetsVisuels' {
            Set-PhotoRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Nom 'VisualFXSetting' -Photo $Valeur['VisualFXSetting'] -Type 'DWord'
            Set-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'UserPreferencesMask' -Photo $Valeur['UserPreferencesMask'] -Type 'Binary'
            Set-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothing' -Photo $Valeur['FontSmoothing'] -Type 'String'
            Set-PhotoRegistre -Chemin 'HKCU:\Control Panel\Desktop' -Nom 'FontSmoothingType' -Photo $Valeur['FontSmoothingType'] -Type 'DWord'
            Set-PhotoRegistre -Chemin 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Nom 'TaskbarAnimations' -Photo $Valeur['TaskbarAnimations'] -Type 'DWord'
        }
        'UsbPcie' {
            Set-ValeurPowerCfg -Plan ([string]$Valeur['GuidPlan']) -SousGroupe $script:SousGroupeUsb -Reglage $script:ReglageUsbSuspend -AC ([int]$Valeur['UsbAC']) -DC ([int]$Valeur['UsbDC'])
            Set-ValeurPowerCfg -Plan ([string]$Valeur['GuidPlan']) -SousGroupe $script:SousGroupePcie -Reglage $script:ReglagePcieAspm -AC ([int]$Valeur['PcieAC']) -DC ([int]$Valeur['PcieDC'])
            $actuel = Get-PlanActuel
            if ($actuel) { & powercfg /setactive $actuel 2>$null | Out-Null }
        }
        'PrioriteWin32' {
            Set-PhotoRegistre -Chemin $script:CheminPriorityControl -Nom 'Win32PrioritySeparation' -Photo $Valeur['Win32PrioritySeparation'] -Type 'DWord'
        }
        'Mpo' {
            Set-PhotoRegistre -Chemin $script:CheminDwm -Nom 'OverlayTestMode' -Photo $Valeur['OverlayTestMode'] -Type 'DWord'
        }
        'PowerThrottlingFortnite' {
            $exe = [string]$Valeur['CheminExe']
            $sortie = & powercfg /powerthrottling reset /path $exe 2>&1
            if ($LASTEXITCODE -ne 0) { throw "powercfg reset a echoue : $($sortie -join ' ')" }
        }
        'ExpertRegistre' {
            foreach ($id in @($Valeur.Keys)) {
                foreach ($entree in @($Valeur[$id].Values)) {
                    Set-PhotoRegistre -Chemin ([string]$entree['Chemin']) -Nom ([string]$entree['Nom']) -Photo $entree['Photo'] -Type ([string]$entree['Type'])
                }
            }
        }
        'ExpertServices' {
            foreach ($id in @($Valeur.Keys)) {
                foreach ($nom in @($Valeur[$id].Keys)) {
                    $info = $Valeur[$id][$nom]
                    $demarrage = [string]$info['Demarrage']
                    if ($demarrage -notin @('Automatic', 'Manual', 'Disabled', 'AutomaticDelayedStart')) { $demarrage = 'Manual' }
                    Set-Service -Name $nom -StartupType $demarrage -ErrorAction Stop
                    if ([string]$info['Etat'] -eq 'Running') {
                        try { Start-Service -Name $nom -ErrorAction Stop }
                        catch { Ecrire-Journal "Service $nom : demarrage remis, mais redemarrage immediat refuse. Il repartira au prochain demarrage du PC si prevu." }
                    }
                }
            }
        }
        'ExpertTaches' {
            foreach ($groupe in @($Valeur.Values)) {
                foreach ($chemin in @($groupe.Keys)) {
                    if ([string]$groupe[$chemin]['Etat'] -ne 'Disabled') {
                        $dossier = Split-Path -Parent $chemin
                        $nom = Split-Path -Leaf $chemin
                        Enable-ScheduledTask -TaskPath ($dossier + '\') -TaskName $nom -ErrorAction Stop | Out-Null
                    }
                }
            }
        }
        'ExpertDebloat' {
            foreach ($id in @($Valeur.Keys)) {
                foreach ($paquet in @($Valeur[$id]['Paquets'])) {
                    $manifeste = Join-Path ([string]$paquet['Dossier']) 'AppxManifest.xml'
                    if (Test-Path -Path $manifeste) {
                        try {
                            Add-AppxPackage -DisableDevelopmentMode -Register $manifeste -ErrorAction Stop
                            Ecrire-Journal "Application reenregistree : $($paquet['Nom'])"
                            continue
                        } catch { }
                    }
                    Ecrire-Journal "Application $($paquet['Nom']) : reinstalle-la depuis le Microsoft Store, Windows a supprime ses fichiers pour ton compte."
                }
            }
        }
        'ExpertReseau' {
            if ($Valeur.ContainsKey('Nagle')) {
                foreach ($guid in @($Valeur['Nagle'].Keys)) {
                    $info = $Valeur['Nagle'][$guid]
                    Set-PhotoRegistre -Chemin ([string]$info['Chemin']) -Nom 'TcpAckFrequency' -Photo $info['TcpAckFrequency'] -Type 'DWord'
                    Set-PhotoRegistre -Chemin ([string]$info['Chemin']) -Nom 'TCPNoDelay' -Photo $info['TCPNoDelay'] -Type 'DWord'
                    Set-PhotoRegistre -Chemin ([string]$info['Chemin']) -Nom 'TcpDelAckTicks' -Photo $info['TcpDelAckTicks'] -Type 'DWord'
                }
            }
            if ($Valeur.ContainsKey('EconomieCarte')) {
                foreach ($nom in @($Valeur['EconomieCarte']['Cartes'])) {
                    try { Enable-NetAdapterPowerManagement -Name ([string]$nom) -ErrorAction Stop }
                    catch { Ecrire-Journal "Carte $nom : economie d'energie pas remise ($($_.Exception.Message))." }
                }
            }
            if ($Valeur.ContainsKey('Dns')) {
                foreach ($index in @($Valeur['Dns'].Keys)) {
                    $anciens = @($Valeur['Dns'][$index]['Serveurs'])
                    if ($anciens.Count -gt 0) {
                        Set-DnsClientServerAddress -InterfaceIndex ([int]$index) -ServerAddresses $anciens -ErrorAction Stop
                    } else {
                        Set-DnsClientServerAddress -InterfaceIndex ([int]$index) -ResetServerAddresses -ErrorAction Stop
                    }
                }
                try { Clear-DnsClientCache -ErrorAction SilentlyContinue } catch { }
            }
        }
        'ExpertMemoire' {
            if ($Valeur.ContainsKey('Compression')) {
                $avant = $Valeur['Compression']['ActiveeAvant']
                if ($avant -eq $true -or $null -eq $avant) {
                    Enable-MMAgent -MemoryCompression -ErrorAction Stop
                }
            }
        }
        'ExpertCpu' {
            if ($Valeur.ContainsKey('CoreParking')) {
                $info = $Valeur['CoreParking']
                Set-ValeurPowerCfg -Plan ([string]$info['GuidPlan']) -SousGroupe $script:SousGroupeCpu -Reglage $script:ReglageCpMinCores -AC ([int]$info['AC']) -DC ([int]$info['DC'])
                $actuel = Get-PlanActuel
                if ($actuel) { & powercfg /setactive $actuel 2>$null | Out-Null }
            }
        }
        default {
            throw "Cle de sauvegarde inconnue : $Cle. Sauvegarde gardee."
        }
    }
}
