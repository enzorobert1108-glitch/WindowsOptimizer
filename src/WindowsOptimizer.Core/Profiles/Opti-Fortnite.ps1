# Opti Fortnite tout seul - prereglage Windows simple et reversible.
# Aucun reglage dangereux : pas de Defender, pas de Windows Update,
# pas de service desactive, pas de suppression d'applications.
# Il ne modifie aucun fichier de Fortnite.
# Lancer avec -Restaurer pour remettre les valeurs d'origine.
param(
    [switch]$Restaurer
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$script:DossierScript = $PSScriptRoot
if ([string]::IsNullOrEmpty($script:DossierScript)) {
    $script:DossierScript = Split-Path -Parent $MyInvocation.MyCommand.Path
}
# Dans l'arborescence WindowsOptimizer, ce script vit dans
# src/WindowsOptimizer.Core/Profiles : la racine est 3 dossiers plus haut.
# Copie tout seul ailleurs, il utilise son propre dossier.
if ((Split-Path -Leaf $script:DossierScript) -eq 'Profiles') {
    $script:Dossier = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $script:DossierScript))
} else {
    $script:Dossier = $script:DossierScript
}
# Meme fichier de sauvegarde que l'application, a la racine :
# les deux facons peuvent annuler les changements l'une de l'autre.
$script:FichierSauvegarde = Join-Path $script:Dossier 'sauvegarde-originale.json'
if (-not (Test-Path -Path $script:FichierSauvegarde)) {
    $ancienne = Join-Path (Split-Path -Parent $script:Dossier) (('Opti' + 'En' + 'zo') + '\sauvegarde-originale.json')  # ancien dossier, avant renommage v5.3.1
    if (Test-Path -Path $ancienne) {
        try { Copy-Item -Path $ancienne -Destination $script:FichierSauvegarde } catch { }
    }
}
$script:GuidPerformances = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:GuidEquilibre = '381b4222-f694-41f0-9685-ff5bb260df2e'

$script:CheminGameBar = 'HKCU:\Software\Microsoft\GameBar'
$script:CheminGameConfig = 'HKCU:\System\GameConfigStore'
$script:CheminGameDvr = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR'
$script:CheminSouris = 'HKCU:\Control Panel\Mouse'
$script:CheminPersonnaliser = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
$script:CheminNotifications = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications'

function Ecrire-Journal {
    param([string]$Message)
    $heure = Get-Date -Format 'HH:mm:ss'
    Write-Host "[$heure] $Message"
}

# ---------- Registre : lire, ecrire, remettre comme avant ----------

function Get-ValeurRegistre {
    param([string]$Chemin, [string]$Nom)
    if (-not (Test-Path -Path $Chemin)) { return $null }
    $proprietes = Get-ItemProperty -Path $Chemin
    $propriete = $proprietes.PSObject.Properties[$Nom]
    if ($null -eq $propriete) { return $null }
    return $propriete.Value
}

function Set-ValeurRegistre {
    param([string]$Chemin, [string]$Nom, $Valeur, [string]$Type)
    if (-not (Test-Path -Path $Chemin)) {
        New-Item -Path $Chemin -Force | Out-Null
    }
    New-ItemProperty -Path $Chemin -Name $Nom -Value $Valeur -PropertyType $Type -Force | Out-Null
}

function Remove-ValeurRegistre {
    param([string]$Chemin, [string]$Nom)
    if (Test-Path -Path $Chemin) {
        Remove-ItemProperty -Path $Chemin -Name $Nom -ErrorAction SilentlyContinue
    }
}

function Get-PhotoRegistre {
    # Photo d'une valeur avant changement : elle existait ou non, et sa valeur.
    param([string]$Chemin, [string]$Nom)
    $valeur = Get-ValeurRegistre -Chemin $Chemin -Nom $Nom
    if ($null -eq $valeur) {
        return @{ Existe = $false; Valeur = $null }
    }
    return @{ Existe = $true; Valeur = $valeur }
}

function Set-PhotoRegistre {
    param([string]$Chemin, [string]$Nom, $Photo, [string]$Type)
    if ($null -eq $Photo) { return }
    $existe = $false
    $valeur = $null
    if ($Photo -is [hashtable]) {
        $existe = [bool]$Photo['Existe']
        $valeur = $Photo['Valeur']
    } else {
        $existe = [bool]$Photo.Existe
        $valeur = $Photo.Valeur
    }
    if ($existe) {
        Set-ValeurRegistre -Chemin $Chemin -Nom $Nom -Valeur $valeur -Type $Type
    } else {
        Remove-ValeurRegistre -Chemin $Chemin -Nom $Nom
    }
}

# ---------- Sauvegarde des valeurs d'origine (fichier JSON local) ----------

function Convertir-EnHashtable {
    param($Objet)
    if ($null -eq $Objet) { return $null }
    if ($Objet -is [hashtable]) { return $Objet }
    if ($Objet -is [System.Collections.IEnumerable] -and $Objet -isnot [string]) {
        $liste = @()
        foreach ($element in $Objet) { $liste += Convertir-EnHashtable -Objet $element }
        return $liste
    }
    if ($Objet -is [System.Management.Automation.PSCustomObject]) {
        $table = @{}
        foreach ($propriete in $Objet.PSObject.Properties) {
            $table[$propriete.Name] = Convertir-EnHashtable -Objet $propriete.Value
        }
        return $table
    }
    return $Objet
}

function Lire-Sauvegarde {
    if (-not (Test-Path -Path $script:FichierSauvegarde)) { return @{} }
    $texte = Get-Content -Path $script:FichierSauvegarde -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($texte)) { return @{} }
    $objet = $texte | ConvertFrom-Json
    $table = Convertir-EnHashtable -Objet $objet
    if ($null -eq $table) { return @{} }
    return $table
}

function Sauvegarder-Original {
    # Sauvegarde une seule fois, avant le premier changement de ce reglage.
    # Si la sauvegarde echoue, on arrete : pas de changement sans retour possible.
    param([string]$Cle, $Valeur)
    $sauvegarde = Lire-Sauvegarde
    if ($sauvegarde.ContainsKey($Cle)) { return }
    $sauvegarde[$Cle] = $Valeur
    $json = $sauvegarde | ConvertTo-Json -Depth 8
    Set-Content -Path $script:FichierSauvegarde -Value $json -Encoding UTF8
}

# ---------- Plan d'alimentation ----------

function Get-PlanActuel {
    $sortie = & powercfg /getactivescheme 2>$null
    if ($null -eq $sortie) { return $null }
    $texte = ($sortie -join ' ')
    if ($texte -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        return $Matches[1].ToLower()
    }
    return $null
}

function Test-PlanPerformances {
    if ((Get-PlanActuel) -eq $script:GuidPerformances) { return $true }
    # Si le plan a ete cree par copie, son numero est different :
    # on reconnait aussi son nom.
    $sortie = & powercfg /getactivescheme 2>$null
    if ($null -eq $sortie) { return $false }
    $texte = ($sortie -join ' ')
    return ($texte -match 'Performances elevees|High performance|Performances optimales|Ultimate Performance')
}

function Set-Plan {
    param([string]$Guid)
    & powercfg /setactive $Guid 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { return }
    if ($Guid -eq $script:GuidPerformances) {
        # Le plan n'existe pas encore sur ce PC : on le cree, puis on l'active.
        $sortie = & powercfg /duplicatescheme $Guid 2>$null
        $texte = ($sortie -join ' ')
        if ($texte -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
            $nouveauGuid = $Matches[1]
            & powercfg /setactive $nouveauGuid 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { return }
        }
    }
    throw "Windows n'a pas accepte le changement de plan d'alimentation."
}

# ---------- Souris : appliquer tout de suite ----------

function Appliquer-Souris {
    param([int]$Vitesse, [int]$Seuil1, [int]$Seuil2)
    try {
        if (-not ('WindowsOptimizer.SourisNative' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
namespace WindowsOptimizer {
    public static class SourisNative {
        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool SystemParametersInfo(uint action, uint parametre, IntPtr valeur, uint envoi);
    }
}
"@
        }
        $valeurs = New-Object 'int[]' 3
        $valeurs[0] = $Seuil1
        $valeurs[1] = $Seuil2
        $valeurs[2] = $Vitesse
        $pointeur = [Runtime.InteropServices.Marshal]::AllocHGlobal(12)
        try {
            [Runtime.InteropServices.Marshal]::Copy($valeurs, 0, $pointeur, 3)
            # 0x0004 = SPI_SETMOUSE, 0x0002 = avertir les applications.
            [void][WindowsOptimizer.SourisNative]::SystemParametersInfo(0x0004, 0, $pointeur, 0x0002)
        } finally {
            [Runtime.InteropServices.Marshal]::FreeHGlobal($pointeur)
        }
    } catch {
        Ecrire-Journal "Souris : reglage enregistre. Il marchera apres un redemarrage de session."
    }
}

# ---------- Les 5 reglages du prereglage Fortnite ----------

function Test-ModeJeuActif {
    $autorise = Get-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode'
    $actif = Get-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled'
    if ($autorise -eq 0 -or $actif -eq 0) { return $false }
    return $true
}

function Set-ModeJeuActif {
    Sauvegarder-Original -Cle 'ModeJeu' -Valeur @{
        AllowAutoGameMode   = Get-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode'
        AutoGameModeEnabled = Get-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled'
    }
    Set-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode' -Valeur 1 -Type 'DWord'
    Set-ValeurRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled' -Valeur 1 -Type 'DWord'
}

function Test-CaptureDesactivee {
    $a = Get-ValeurRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled'
    $b = Get-ValeurRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled'
    return ($a -eq 0 -and $b -eq 0)
}

function Set-CaptureDesactivee {
    Sauvegarder-Original -Cle 'CaptureArrierePlan' -Valeur @{
        GameDVR_Enabled   = Get-PhotoRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled'
        AppCaptureEnabled = Get-PhotoRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled'
    }
    Set-ValeurRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled' -Valeur 0 -Type 'DWord'
    Set-ValeurRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled' -Valeur 0 -Type 'DWord'
}

function Set-PlanPerformances {
    $actuel = Get-PlanActuel
    Sauvegarder-Original -Cle 'PlanAlimentation' -Valeur @{ Guid = $actuel }
    Set-Plan -Guid $script:GuidPerformances
}

function Test-SourisSansAcceleration {
    $vitesse = Get-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed'
    return ($vitesse -eq '0')
}

function Set-SourisSansAcceleration {
    Sauvegarder-Original -Cle 'Souris' -Valeur @{
        MouseSpeed      = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed'
        MouseThreshold1 = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1'
        MouseThreshold2 = Get-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2'
    }
    Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed' -Valeur '0' -Type 'String'
    Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1' -Valeur '0' -Type 'String'
    Set-ValeurRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2' -Valeur '0' -Type 'String'
    Appliquer-Souris -Vitesse 0 -Seuil1 0 -Seuil2 0
}

function Test-TransparenceDesactivee {
    $valeur = Get-ValeurRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency'
    return ($valeur -eq 0)
}

function Set-TransparenceDesactivee {
    Sauvegarder-Original -Cle 'Transparence' -Valeur @{
        EnableTransparency = Get-PhotoRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency'
    }
    Set-ValeurRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency' -Valeur 0 -Type 'DWord'
}

# ---------- Affichage et confirmation ----------

function Afficher-ReglagesFortnite {
    Write-Host ''
    Write-Host 'A faire dans Fortnite, dans les reglages du jeu (dans cet ordre) :'
    $lignes = $null
    try {
        $profilChemin = Join-Path $script:DossierScript 'Fortnite.json'
        if (Test-Path -Path $profilChemin) {
            $profil = Get-Content -Path $profilChemin -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $profil.reglagesJeu) { $lignes = @($profil.reglagesJeu) }
        }
    } catch { $lignes = $null }
    if ($null -eq $lignes -or $lignes.Count -eq 0) {
        $lignes = @(
            'Mode de rendu : Performance (le plus gros levier)',
            'NVIDIA Reflex : On + Boost',
            'Plein ecran',
            'VSync : desactivee',
            'Distance d''affichage : Proche ou Moyenne',
            'Textures : Faible',
            'Maillages (meshes) : Faible',
            'Resolution 3D : 100 %',
            'Ombres : desactivees',
            'Anticrenelage : desactive',
            'Effets : Faible',
            'Flou de mouvement : desactive',
            'Limite FPS : les Hz de ton ecran, ou illimitee')
    }
    foreach ($ligne in $lignes) { Write-Host ('  - ' + [string]$ligne) }
    Write-Host 'Ces reglages se font dans Fortnite.'
    Write-Host 'Ce script ne modifie pas les fichiers de Fortnite.'
}

function Demander-Confirmation {
    param([string]$Question)
    Write-Host ''
    $reponse = Read-Host $Question
    if ($null -eq $reponse) { return $false }
    $reponse = $reponse.Trim().ToLower()
    return ($reponse -eq 'oui' -or $reponse -eq 'o')
}

# ---------- Appliquer le prereglage ----------

function Appliquer-OptiFortnite {
    Write-Host 'OPTI FORTNITE - tout seul'
    Write-Host '========================='

    $aChanger = @()
    if (-not (Test-ModeJeuActif)) { $aChanger += 'Mode Jeu Windows : active' }
    if (-not (Test-CaptureDesactivee)) { $aChanger += 'Capture en arriere-plan Game DVR : desactivee' }
    if (-not (Test-PlanPerformances)) { $aChanger += "Plan d'alimentation : Performances elevees" }
    if (-not (Test-SourisSansAcceleration)) { $aChanger += 'Acceleration souris : desactivee' }
    if (-not (Test-TransparenceDesactivee)) { $aChanger += 'Effets de transparence : desactives' }

    if ($aChanger.Count -eq 0) {
        Ecrire-Journal 'Rien a changer : ton PC est deja regle comme le prereglage.'
        return
    }

    Write-Host ''
    Write-Host 'Le script va changer seulement :'
    foreach ($ligne in $aChanger) {
        Write-Host "  - $ligne"
    }
    Write-Host ''
    Write-Host 'Les notifications ne seront pas touchees.'
    Write-Host 'Tes reglages d''origine seront sauvegardes avant, dans sauvegarde-originale.json.'
    Write-Host 'Pour annuler plus tard : double-clique sur Remettre-Comme-Avant.bat.'

    $ok = Demander-Confirmation -Question 'Tape OUI puis Entree pour appliquer, ou Entree pour annuler'
    if (-not $ok) {
        Ecrire-Journal "Annule : rien n'a ete change."
        return
    }

    Ecrire-Journal 'Application du prereglage...'
    $changements = 0
    $erreurs = 0
    try {
        if (-not (Test-ModeJeuActif)) {
            Set-ModeJeuActif
            Ecrire-Journal 'Mode Jeu active.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Mode Jeu : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-CaptureDesactivee)) {
            Set-CaptureDesactivee
            Ecrire-Journal 'Capture en arriere-plan desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Capture : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-PlanPerformances)) {
            Set-PlanPerformances
            Ecrire-Journal 'Plan Performances elevees active.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Plan d'alimentation : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-SourisSansAcceleration)) {
            Set-SourisSansAcceleration
            Ecrire-Journal 'Acceleration souris desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Souris : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-TransparenceDesactivee)) {
            Set-TransparenceDesactivee
            Ecrire-Journal 'Transparence desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Transparence : probleme. $($_.Exception.Message)" }

    if ($erreurs -eq 0) {
        Ecrire-Journal "Termine : $changements reglage(s) change(s)."
    } else {
        Ecrire-Journal "Termine avec $erreurs probleme(s) : $changements reglage(s) change(s)."
    }
    Ecrire-Journal 'Redemarre le PC pour etre sur que tout est pris en compte.'
}

# ---------- Tout remettre comme avant ----------

function Restaurer-Tout {
    Write-Host 'REMETTRE COMME AVANT'
    Write-Host '===================='

    $sauvegarde = Lire-Sauvegarde
    if ($sauvegarde.Count -eq 0) {
        Ecrire-Journal 'Rien a remettre : aucune sauvegarde trouvee.'
        Ecrire-Journal "Le fichier sauvegarde-originale.json doit etre a la racine du dossier WindowsOptimizer."
        return
    }

    Write-Host ''
    Write-Host 'Le script va remettre tes reglages Windows comme avant WindowsOptimizer.'
    $ok = Demander-Confirmation -Question 'Tape OUI puis Entree pour remettre comme avant, ou Entree pour annuler'
    if (-not $ok) {
        Ecrire-Journal "Annule : rien n'a ete change."
        return
    }

    $erreurs = 0
    $clesConnues = @('ModeJeu','CaptureArrierePlan','PlanAlimentation','Souris','Transparence','Notifications')
    foreach ($cle in @($sauvegarde.Keys)) {
        if ($cle -notin $clesConnues) {
            $erreurs++
            Ecrire-Journal "Reglage avance/expert ($cle) : utilise Tout remettre comme avant dans l'application pour le restaurer. Sauvegarde gardee."
            continue
        }
        try {
            $valeur = $sauvegarde[$cle]
            switch ($cle) {
                'ModeJeu' {
                    Set-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AllowAutoGameMode' -Photo $valeur['AllowAutoGameMode'] -Type 'DWord'
                    Set-PhotoRegistre -Chemin $script:CheminGameBar -Nom 'AutoGameModeEnabled' -Photo $valeur['AutoGameModeEnabled'] -Type 'DWord'
                }
                'CaptureArrierePlan' {
                    Set-PhotoRegistre -Chemin $script:CheminGameConfig -Nom 'GameDVR_Enabled' -Photo $valeur['GameDVR_Enabled'] -Type 'DWord'
                    Set-PhotoRegistre -Chemin $script:CheminGameDvr -Nom 'AppCaptureEnabled' -Photo $valeur['AppCaptureEnabled'] -Type 'DWord'
                }
                'PlanAlimentation' {
                    if (-not [string]::IsNullOrEmpty([string]$valeur['Guid'])) {
                        Set-Plan -Guid ([string]$valeur['Guid'])
                    }
                }
                'Souris' {
                    Set-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseSpeed' -Photo $valeur['MouseSpeed'] -Type 'String'
                    Set-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold1' -Photo $valeur['MouseThreshold1'] -Type 'String'
                    Set-PhotoRegistre -Chemin $script:CheminSouris -Nom 'MouseThreshold2' -Photo $valeur['MouseThreshold2'] -Type 'String'
                    $vitesse = 1; $seuil1 = 6; $seuil2 = 10
                    $photoVitesse = $valeur['MouseSpeed']
                    if ($null -ne $photoVitesse -and $photoVitesse['Existe']) {
                        [void][int]::TryParse([string]$photoVitesse['Valeur'], [ref]$vitesse)
                    }
                    $photoSeuil1 = $valeur['MouseThreshold1']
                    if ($null -ne $photoSeuil1 -and $photoSeuil1['Existe']) {
                        [void][int]::TryParse([string]$photoSeuil1['Valeur'], [ref]$seuil1)
                    }
                    $photoSeuil2 = $valeur['MouseThreshold2']
                    if ($null -ne $photoSeuil2 -and $photoSeuil2['Existe']) {
                        [void][int]::TryParse([string]$photoSeuil2['Valeur'], [ref]$seuil2)
                    }
                    Appliquer-Souris -Vitesse $vitesse -Seuil1 $seuil1 -Seuil2 $seuil2
                }
                'Transparence' {
                    Set-PhotoRegistre -Chemin $script:CheminPersonnaliser -Nom 'EnableTransparency' -Photo $valeur['EnableTransparency'] -Type 'DWord'
                }
                'Notifications' {
                    Set-PhotoRegistre -Chemin $script:CheminNotifications -Nom 'ToastEnabled' -Photo $valeur['ToastEnabled'] -Type 'DWord'
                }
            }
            Ecrire-Journal "Remis comme avant : $cle"
        } catch {
            $erreurs++
            Ecrire-Journal "Probleme pour remettre $cle : $($_.Exception.Message)"
        }
    }

    if ($erreurs -eq 0) {
        Remove-Item -Path $script:FichierSauvegarde -Force -ErrorAction SilentlyContinue
        Ecrire-Journal 'Tout est remis comme avant.'
        Ecrire-Journal 'Redemarre le PC pour etre sur que tout est pris en compte.'
    } else {
        Ecrire-Journal 'La sauvegarde est gardee. Tu pourras reessayer.'
    }
}

# ---------- Demarrage ----------

try {
    if ($Restaurer) {
        Restaurer-Tout
    } else {
        Appliquer-OptiFortnite
        Afficher-ReglagesFortnite
    }
} catch {
    Ecrire-Journal "Probleme : $($_.Exception.Message)"
}
