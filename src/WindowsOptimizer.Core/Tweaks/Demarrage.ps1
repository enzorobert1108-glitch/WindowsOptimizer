# Gestionnaire de demarrage v4 : HKCU et raccourcis utilisateur modifiables
# de facon reversible (sauvegarde avant), HKLM et raccourcis communs en
# lecture seule. Confirmation avant chaque changement.

$script:CheminRunHKCU = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

function Test-EntreeDemarrageCritique {
    param([string]$Nom, [string]$Commande)
    $texte = ($Nom + ' ' + $Commande)
    return ($texte -match 'defender|antivirus|security|securite|securite|realtek|audio|nvidia|amd|intel|logitech|razer|corsair|synapse|onedrive|windows')
}

function Get-CleSauvegardeDemarrage {
    param([string]$Prefixe, [string]$Nom)
    $propre = ($Nom -replace '[^A-Za-z0-9]', '_')
    if ($propre.Length -gt 60) { $propre = $propre.Substring(0, 60) }
    return ($Prefixe + '-' + $propre)
}

function Get-DossierDemarrageDesactive {
    return (Join-Path $script:Racine 'demarrage-desactive')
}

function Get-EntreesDemarrage {
    $entrees = @()
    # HKCU Run : modifiable.
    if (Test-Path -Path $script:CheminRunHKCU) {
        $proprietes = Get-ItemProperty -Path $script:CheminRunHKCU
        foreach ($propriete in $proprietes.PSObject.Properties) {
            if ($propriete.Name -match '^PS') { continue }
            $commande = [string]$propriete.Value
            $entrees += @{
                Nom = $propriete.Name; Source = 'HKCU'; Commande = $commande
                Modifiable = $true; Desactive = $false
                Critique = (Test-EntreeDemarrageCritique -Nom $propriete.Name -Commande $commande)
                Affichage = "$($propriete.Name)  (pour toi, modifiable)"
            }
        }
    }
    # HKLM Run : lecture seule.
    foreach ($chemin in @('HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
            'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run')) {
        if (Test-Path -Path $chemin) {
            $proprietes = Get-ItemProperty -Path $chemin
            foreach ($propriete in $proprietes.PSObject.Properties) {
                if ($propriete.Name -match '^PS') { continue }
                $entrees += @{
                    Nom = $propriete.Name; Source = 'HKLM'
                    Commande = [string]$propriete.Value
                    Modifiable = $false; Desactive = $false; Critique = $false
                    Affichage = "$($propriete.Name)  (pour tout le PC, lecture seule)"
                }
            }
        }
    }
    # Raccourcis dossier Startup utilisateur : modifiable.
    $dossierUtilisateur = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'
    if (Test-Path -Path $dossierUtilisateur) {
        Get-ChildItem -Path $dossierUtilisateur -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -ne 'desktop.ini' } |
            ForEach-Object {
                $entrees += @{
                    Nom = $_.BaseName; Source = 'RaccourciUtilisateur'
                    Commande = $_.FullName; Fichier = $_.FullName
                    Modifiable = $true; Desactive = $false
                    Critique = (Test-EntreeDemarrageCritique -Nom $_.BaseName -Commande $_.FullName)
                    Affichage = "$($_.BaseName)  (raccourci pour toi, modifiable)"
                }
            }
    }
    # Raccourcis communs : lecture seule.
    $dossierCommun = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup'
    if (Test-Path -Path $dossierCommun) {
        Get-ChildItem -Path $dossierCommun -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -ne 'desktop.ini' } |
            ForEach-Object {
                $entrees += @{
                    Nom = $_.BaseName; Source = 'RaccourciCommun'
                    Commande = $_.FullName; Fichier = $_.FullName
                    Modifiable = $false; Desactive = $false; Critique = $false
                    Affichage = "$($_.BaseName)  (raccourci pour tout le PC, lecture seule)"
                }
            }
    }
    # Entrees desactivees par WindowsOptimizer, retrouvees dans la sauvegarde.
    try {
        $sauvegarde = Lire-Sauvegarde
        if ($sauvegarde.ContainsKey('Demarrage')) {
            foreach ($cle in @($sauvegarde['Demarrage'].Keys)) {
                $info = $sauvegarde['Demarrage'][$cle]
                $nom = [string]$info['Nom']
                $dejaLa = @($entrees | Where-Object {
                    $_.Nom -eq $nom -and -not $_.Desactive }).Count -gt 0
                if ($dejaLa) { continue }
                $entrees += @{
                    Nom = $nom; Source = 'Desactive'; Commande = [string]$info['Valeur']
                    Modifiable = $true; Desactive = $true; Critique = $false
                    CleSauvegarde = $cle
                    Affichage = "$nom  (DESACTIVE par WindowsOptimizer, reactivable)"
                }
            }
        }
    } catch { }
    return $entrees
}

function Disable-EntreeDemarrage {
    param($Entree)
    if (-not $Entree.Modifiable -or $Entree.Desactive) {
        throw "Cette entree est en lecture seule ou deja desactivee."
    }
    if ($Entree.Source -eq 'HKCU') {
        $typeValeur = 'String'
        try {
            $cleRegistre = Get-Item -Path $script:CheminRunHKCU
            $typeValeur = $cleRegistre.GetValueKind($Entree.Nom).ToString()
        } catch { }
        $cle = Get-CleSauvegardeDemarrage -Prefixe 'reg' -Nom $Entree.Nom
        Sauvegarder-OriginalFusion -Cle 'Demarrage' -SousValeurs @{
            $cle = @{
                Type = 'RegistreHKCU'; Nom = $Entree.Nom
                Valeur = $Entree.Commande; TypeValeur = $typeValeur
            }
        }
        Remove-ItemProperty -Path $script:CheminRunHKCU -Name $Entree.Nom -ErrorAction Stop
        return "Demarrage desactive : $($Entree.Nom). Valeur sauvegardee, reactivable ici ou avec Tout remettre comme avant."
    }
    if ($Entree.Source -eq 'RaccourciUtilisateur') {
        $dossier = Get-DossierDemarrageDesactive
        if (-not (Test-Path -Path $dossier)) {
            New-Item -Path $dossier -ItemType Directory -Force | Out-Null
        }
        $nomFichier = Split-Path -Leaf $Entree.Fichier
        $destination = Join-Path $dossier $nomFichier
        if (Test-Path -Path $destination) {
            throw "Un raccourci du meme nom est deja dans demarrage-desactive, je ne touche a rien."
        }
        $cle = Get-CleSauvegardeDemarrage -Prefixe 'raccourci' -Nom $nomFichier
        Sauvegarder-OriginalFusion -Cle 'Demarrage' -SousValeurs @{
            $cle = @{
                Type = 'Raccourci'; Nom = $Entree.Nom; Valeur = $Entree.Fichier
                Origine = $Entree.Fichier; Destination = $destination
                NomFichier = $nomFichier
            }
        }
        Move-Item -Path $Entree.Fichier -Destination $destination -ErrorAction Stop
        return "Demarrage desactive : $($Entree.Nom). Raccourci deplace dans demarrage-desactive, reactivable ici ou avec Tout remettre comme avant."
    }
    throw "Source de demarrage inconnue : $($Entree.Source)"
}

function Enable-EntreeDemarrage {
    param($Entree)
    if (-not $Entree.Desactive) {
        throw "Cette entree n'est pas desactivee par WindowsOptimizer."
    }
    $sauvegarde = Lire-Sauvegarde
    if (-not $sauvegarde.ContainsKey('Demarrage')) {
        throw "Aucune sauvegarde de demarrage trouvee."
    }
    $info = $sauvegarde['Demarrage'][$Entree.CleSauvegarde]
    if ($null -eq $info) { throw "Entree introuvable dans la sauvegarde." }
    Restore-EntreeDemarrage -Info $info
    return "Demarrage reactive : $($Entree.Nom)."
}

function Restore-EntreeDemarrage {
    param($Info)
    if ([string]$Info['Type'] -eq 'RegistreHKCU') {
        $typeValeur = [string]$Info['TypeValeur']
        if ($typeValeur -notin @('String', 'ExpandString')) { $typeValeur = 'String' }
        Set-ValeurRegistre -Chemin $script:CheminRunHKCU -Nom ([string]$Info['Nom']) `
            -Valeur ([string]$Info['Valeur']) -Type $typeValeur
        return
    }
    if ([string]$Info['Type'] -eq 'Raccourci') {
        $destination = [string]$Info['Destination']
        $origine = [string]$Info['Origine']
        if (Test-Path -Path $destination) {
            if (Test-Path -Path $origine) {
                throw "Le raccourci existe deja a sa place d'origine, je ne l'ecrase pas."
            }
            $dossierOrigine = Split-Path -Parent $origine
            if (-not (Test-Path -Path $dossierOrigine)) {
                New-Item -Path $dossierOrigine -ItemType Directory -Force | Out-Null
            }
            Move-Item -Path $destination -Destination $origine -ErrorAction Stop
        }
        return
    }
    throw "Type d'entree de demarrage inconnu : $($Info['Type'])"
}

function Restore-Demarrage {
    param($Valeur)
    foreach ($cle in @($Valeur.Keys)) {
        Restore-EntreeDemarrage -Info $Valeur[$cle]
    }
}
