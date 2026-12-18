# Reglages de base surs et reversibles.
# ---------- Les réglages (sûrs et réversibles) ----------

$script:CheminGameBar = 'HKCU:\Software\Microsoft\GameBar'
$script:CheminGameConfig = 'HKCU:\System\GameConfigStore'
$script:CheminGameDvr = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'
$script:CheminSouris = 'HKCU:\Control Panel\Mouse'
$script:CheminPersonnaliser = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$script:CheminNotifications = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications'

function Test-ModeJeuActif {
    $autorise = Get-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode'
    $actif = Get-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled'
    if ($autorise -eq 0 -or $actif -eq 0) { return $false }
    return $true
}

function Set-ModeJeu {
    param([bool]$Activer)
    Sauvegarder-Original -Cle 'ModeJeu' -Valeur @{
        AllowAutoGameMode  = Get-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode'
        AutoGameModeEnabled = Get-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled'
    }
    $valeur = 0
    if ($Activer) { $valeur = 1 }
    Set-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode' -Valeur $valeur -Type 'DWord'
    Set-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled' -Valeur $valeur -Type 'DWord'
}

function Test-CaptureDesactivee {
    $a = Get-ValeurRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled'
    $b = Get-ValeurRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled'
    return ($a -eq 0 -and $b -eq 0)
}

function Set-CaptureDesactivee {
    param([bool]$Desactiver)
    Sauvegarder-Original -Cle 'CaptureArrierePlan' -Valeur @{
        GameDVR_Enabled   = Get-PhotoRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled'
        AppCaptureEnabled = Get-PhotoRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled'
    }
    $valeur = 1
    if ($Desactiver) { $valeur = 0 }
    Set-ValeurRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled' -Valeur $valeur -Type 'DWord'
    Set-ValeurRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled' -Valeur $valeur -Type 'DWord'
}

function Set-PlanOpti {
    param([bool]$Performances)
    $actuel = Get-PlanActuel
    Sauvegarder-Original -Cle 'PlanAlimentation' -Valeur @{ Guid = $actuel }
    if ($Performances) {
        Set-Plan -Guid $script:GuidPerformances
    } else {
        Set-Plan -Guid $script:GuidEquilibre
    }
}

function Test-PlanPerformances {
    if ((Get-PlanActuel) -eq $script:GuidPerformances) { return $true }
    # Si le plan a été créé par copie, son numéro est différent :
    # on reconnaît aussi son nom.
    $sortie = & powercfg /getactivescheme 2>$null
    if ($null -eq $sortie) { return $false }
    $texte = ($sortie -join ' ')
    return ($texte -match 'Performances élevées|High performance|Performances optimales|Ultimate Performance')
}

function Test-SourisSansAcceleration {
    $vitesse = Get-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed'
    return ($vitesse -eq '0')
}

function Set-SourisSansAcceleration {
    param([bool]$DesactiverAcceleration)
    Sauvegarder-Original -Cle 'Souris' -Valeur @{
        MouseSpeed      = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed'
        MouseThreshold1 = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1'
        MouseThreshold2 = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2'
    }
    if ($DesactiverAcceleration) {
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed' -Valeur '0' -Type 'String'
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1' -Valeur '0' -Type 'String'
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2' -Valeur '0' -Type 'String'
        Appliquer-Souris -Vitesse 0 -Seuil1 0 -Seuil2 0
    } else {
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed' -Valeur '1' -Type 'String'
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1' -Valeur '6' -Type 'String'
        Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2' -Valeur '10' -Type 'String'
        Appliquer-Souris -Vitesse 1 -Seuil1 6 -Seuil2 10
    }
}

function Test-TransparenceDesactivee {
    $valeur = Get-ValeurRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency'
    return ($valeur -eq 0)
}

function Set-TransparenceDesactivee {
    param([bool]$Desactiver)
    Sauvegarder-Original -Cle 'Transparence' -Valeur @{
        EnableTransparency = Get-PhotoRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency'
    }
    $valeur = 1
    if ($Desactiver) { $valeur = 0 }
    Set-ValeurRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency' -Valeur $valeur -Type 'DWord'
}

function Test-NotificationsDesactivees {
    $valeur = Get-ValeurRegistre -Chemin $script:CheminNotifications -Nom 'ToastEnabled'
    return ($valeur -eq 0)
}

function Set-NotificationsDesactivees {
    param([bool]$Desactiver)
    Sauvegarder-Original -Cle 'Notifications' -Valeur @{
        ToastEnabled = Get-PhotoRegistre -Chemin $script:CheminNotifications -Nom 'ToastEnabled'
    }
    $valeur = 1
    if ($Desactiver) { $valeur = 0 }
    Set-ValeurRegistre -Chemin $script:CheminNotifications -Nom 'ToastEnabled' -Valeur $valeur -Type 'DWord'
}

function Get-EtatHags {
    # Lecture seule : on ne force jamais ce reglage.
    $valeur = Get-ValeurRegistre -Chemin 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Nom 'HwSchMode'
    if ($valeur -eq 2) { return 'Actuellement : HAGS activé' }
    if ($valeur -eq 1) { return 'Actuellement : HAGS désactivé' }
    return 'Actuellement : HAGS en réglage par défaut de Windows'
}

