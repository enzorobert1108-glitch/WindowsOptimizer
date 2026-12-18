# Mise a jour depuis GitHub (auto-update).
# Regles : jamais forcee, jamais silencieuse. Verification en lecture seule,
# confirmation de l'utilisateur avant tout telechargement, backup date de l'ancienne
# version, donnees utilisateur preservees, retour arriere si ca echoue.
# Depot prive : GitHub repond 404 sans authentification. On le dit
# simplement, on ne demande aucun token et on ne stocke aucun secret.

function Get-InfosVersionLocale {
    $infos = @{
        Version = '5.3.0'
        Depot   = 'enzorobert1108-glitch/WindowsOptimizer'
        Branche = 'main'
    }
    try {
        $chemin = Join-Path $script:Racine 'version.json'
        if (Test-Path -Path $chemin) {
            $objet = Get-Content -Path $chemin -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($objet.version) { $infos.Version = [string]$objet.version }
            if ($objet.depot)   { $infos.Depot   = [string]$objet.depot }
            if ($objet.branche) { $infos.Branche = [string]$objet.branche }
        }
    } catch {
        # version.json illisible : on garde les valeurs de secours ci-dessus.
    }
    return $infos
}

function ConvertTo-VersionComparable {
    param([string]$Texte)
    if ([string]::IsNullOrWhiteSpace($Texte)) { return $null }
    $propre = $Texte.Trim().TrimStart('v', 'V')
    try { return [version]$propre } catch { return $null }
}

function Test-ElementUtilisateurPreserve {
    param([string]$Nom)
    # L'exe compile reste en place : il tourne pendant la mise a jour et
    # l'archive GitHub ne contient pas d'exe, il chargera les nouveaux src/.
    if ($Nom -in @('sauvegarde-originale.json', 'benchmarks.json', 'demarrage-desactive', 'WindowsOptimizer.exe')) {
        return $true
    }
    if ($Nom -like 'backup-avant-maj-*') { return $true }
    if ($Nom -like '*configuration*.json') { return $true }
    if ($Nom -like 'journal*.txt') { return $true }
    if ($Nom -like '*.log') { return $true }
    return $false
}

function Set-EtatMaj {
    param([string]$Texte)
    try {
        if ($null -ne $script:TxtMajEtat) { $script:TxtMajEtat.Text = $Texte }
    } catch { }
}

function Verifier-MiseAJour {
    # Retourne : Etat = a-jour | nouvelle | inaccessible | erreur
    $local = Get-InfosVersionLocale
    $resultat = @{
        Etat            = 'erreur'
        VersionLocale   = $local.Version
        VersionDistante = $null
        Depot           = $local.Depot
        Branche         = $local.Branche
        Message         = ''
    }
    $url = "https://raw.githubusercontent.com/$($local.Depot)/$($local.Branche)/version.json"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $reponse = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 5 `
            -Headers @{ 'User-Agent' = 'WindowsOptimizer-OptiEnzo' }
        $distant = $reponse.Content | ConvertFrom-Json
        if (-not $distant.version) { throw 'version.json distant sans numero de version.' }
        $resultat.VersionDistante = [string]$distant.version
        $vLocale = ConvertTo-VersionComparable $local.Version
        $vDistante = ConvertTo-VersionComparable ([string]$distant.version)
        if ($null -eq $vLocale -or $null -eq $vDistante) {
            $resultat.Message = "Version illisible (locale $($local.Version), distante $($distant.version)) : mise a jour non proposee."
            return $resultat
        }
        if ($vDistante -gt $vLocale) {
            $resultat.Etat = 'nouvelle'
            $resultat.Message = "Nouvelle version disponible : $($local.Version) -> $($distant.version)."
        } else {
            $resultat.Etat = 'a-jour'
            $resultat.Message = "Tu as deja la derniere version ($($local.Version))."
        }
    } catch {
        $code = $null
        try { $code = [int]$_.Exception.Response.StatusCode } catch { }
        if ($code -eq 404 -or $code -eq 401 -or $code -eq 403) {
            $resultat.Etat = 'inaccessible'
            $resultat.Message = "Depot prive ou pas encore accessible : mise a jour auto impossible sans le rendre public. Aucun token n'est demande, rien n'est telecharge."
        } else {
            $resultat.Etat = 'erreur'
            $resultat.Message = "Verification impossible pour le moment (reseau ou GitHub). Rien n'a ete change. Detail : $($_.Exception.Message)"
        }
    }
    return $resultat
}

function Verifier-MiseAJourAuLancement {
    # Verification discrete : journal + texte dans la section, aucun popup,
    # aucun telechargement. L'utilisateur clique le bouton s'il veut installer.
    try {
        $r = Verifier-MiseAJour
        if ($r.Etat -eq 'nouvelle') {
            Set-EtatMaj "Nouvelle version disponible : $($r.VersionLocale) -> $($r.VersionDistante). Clique " Verifier les mises a jour " pour l'installer, rien ne se fera sans ton accord."
            Ecrire-Journal "Mise a jour disponible : $($r.VersionLocale) -> $($r.VersionDistante). Rien n'est installe sans confirmation."
        } elseif ($r.Etat -eq 'a-jour') {
            Set-EtatMaj "Version $($r.VersionLocale) : c'est la derniere."
            Ecrire-Journal "Mise a jour : version $($r.VersionLocale), deja a jour."
        } else {
            Set-EtatMaj "Version $($r.VersionLocale). Verification auto : $($r.Message)"
            Ecrire-Journal "Mise a jour au lancement : $($r.Message)"
        }
    } catch {
        Ecrire-Journal "Mise a jour au lancement : verification ignoree. $($_.Exception.Message)"
    }
}

function Installer-MiseAJour {
    param([hashtable]$Verification)
    $depot = $Verification.Depot
    $branche = $Verification.Branche
    $urlZip = "https://github.com/$depot/archive/refs/heads/$branche.zip"
    $horodatage = Get-Date -Format 'yyyyMMdd-HHmmss'
    $dossierTemp = Join-Path $env:TEMP "WindowsOptimizer-maj-$horodatage"
    $fichierZip = Join-Path $env:TEMP "WindowsOptimizer-maj-$horodatage.zip"
    $nomBackup = "backup-avant-maj-$horodatage"
    $dossierBackup = Join-Path $script:Racine $nomBackup
    $deplaces = @()
    $remplacementCommence = $false
    try {
        Ecrire-Journal "Mise a jour : telechargement de $urlZip ..."
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $urlZip -UseBasicParsing -TimeoutSec 120 `
            -Headers @{ 'User-Agent' = 'WindowsOptimizer-OptiEnzo' } -OutFile $fichierZip
        if (-not (Test-Path -Path $fichierZip) -or (Get-Item $fichierZip).Length -lt 1024) {
            throw 'Le fichier telecharge est vide ou trop petit.'
        }
        New-Item -ItemType Directory -Path $dossierTemp -Force | Out-Null
        Expand-Archive -Path $fichierZip -DestinationPath $dossierTemp -Force

        # L'archive GitHub contient un dossier racine (ex. WindowsOptimizer-main)
        # dont le contenu est le programme. On le retrouve sans supposer son nom.
        $source = $null
        $candidats = @($dossierTemp) + @(Get-ChildItem -Path $dossierTemp -Directory | ForEach-Object { $_.FullName })
        foreach ($candidat in $candidats) {
            if ((Test-Path -Path (Join-Path $candidat 'version.json')) -and
                (Test-Path -Path (Join-Path $candidat 'Lancer-WindowsOptimizer.bat'))) {
                $source = $candidat
                break
            }
        }
        if ($null -eq $source) {
            throw "Le zip telecharge ne contient pas WindowsOptimizer (version.json ou lanceur introuvable). Rien n'a ete change."
        }
        $versionTelechargee = (Get-Content -Path (Join-Path $source 'version.json') -Raw -Encoding UTF8 | ConvertFrom-Json).version
        $vLocale = ConvertTo-VersionComparable $Verification.VersionLocale
        $vNouvelle = ConvertTo-VersionComparable ([string]$versionTelechargee)
        if ($null -eq $vNouvelle -or $vNouvelle -le $vLocale) {
            throw "La version telechargee ($versionTelechargee) n'est pas plus recente que la tienne ($($Verification.VersionLocale)). Rien n'a ete change."
        }

        # Backup date : on DEPLACE l'ancien programme dedans, donc le retour
        # arriere est un simple deplacement inverse. Les donnees utilisateur
        # (sauvegarde, benchmarks, configuration, demarrage-desactive,
        # journal, anciens backups) ne sont jamais touchees.
        New-Item -ItemType Directory -Path $dossierBackup -Force | Out-Null
        $remplacementCommence = $true
        foreach ($element in @(Get-ChildItem -Path $script:Racine -Force)) {
            if ($element.Name -eq $nomBackup) { continue }
            if (Test-ElementUtilisateurPreserve $element.Name) { continue }
            Move-Item -Path $element.FullName -Destination $dossierBackup -Force
            $deplaces += $element.Name
        }
        foreach ($element in @(Get-ChildItem -Path $source -Force)) {
            if (Test-ElementUtilisateurPreserve $element.Name) { continue }
            Copy-Item -Path $element.FullName -Destination $script:Racine -Recurse -Force
        }
        if (-not (Test-Path -Path (Join-Path $script:Racine 'version.json')) -or
            -not (Test-Path -Path (Join-Path $script:Racine 'Lancer-WindowsOptimizer.bat')) -or
            -not (Test-Path -Path (Join-Path $script:Racine 'src\WindowsOptimizer.WPF\WindowsOptimizer.ps1'))) {
            throw "La nouvelle version semble incomplete apres copie."
        }
        Ecrire-Journal "Mise a jour installee : $($Verification.VersionLocale) -> $versionTelechargee. Ancienne version gardee dans $nomBackup. Tes donnees (sauvegarde-originale.json, benchmarks.json, configuration, demarrage-desactive, journal) sont preservees."
        Set-EtatMaj "Mise a jour installee : $($Verification.VersionLocale) -> $versionTelechargee. Ancienne version dans le dossier $nomBackup."
        return $true
    } catch {
        $messageErreur = $_.Exception.Message
        if ($remplacementCommence) {
            # Retour arriere : enlever ce qui a ete copie, remettre l'ancien.
            try {
                foreach ($element in @(Get-ChildItem -Path $script:Racine -Force)) {
                    if ($element.Name -eq $nomBackup) { continue }
                    if (Test-ElementUtilisateurPreserve $element.Name) { continue }
                    Remove-Item -Path $element.FullName -Recurse -Force
                }
                foreach ($nom in $deplaces) {
                    $ancien = Join-Path $dossierBackup $nom
                    if (Test-Path -Path $ancien) {
                        Move-Item -Path $ancien -Destination $script:Racine -Force
                    }
                }
                Ecrire-Journal "Mise a jour echouee, ancienne version restauree depuis $nomBackup. Detail : $messageErreur"
                Set-EtatMaj "Mise a jour echouee : ton ancienne version a ete restauree, rien n'est casse. Backup : $nomBackup."
            } catch {
                Ecrire-Journal "Mise a jour echouee ET restauration automatique incomplete. Ton ancienne version est dans le dossier $nomBackup : recopie son contenu a la racine de WindowsOptimizer. Detail : $messageErreur / $($_.Exception.Message)"
                Set-EtatMaj "Mise a jour echouee. Ancienne version dans le dossier $nomBackup, a recopier a la racine si le logiciel ne se lance plus."
            }
        } else {
            Ecrire-Journal "Mise a jour annulee avant tout changement : $messageErreur"
            Set-EtatMaj "Mise a jour non installee, rien n'a ete change. $messageErreur"
        }
        return $false
    } finally {
        try { if (Test-Path -Path $fichierZip) { Remove-Item -Path $fichierZip -Force } } catch { }
        try { if (Test-Path -Path $dossierTemp) { Remove-Item -Path $dossierTemp -Recurse -Force } } catch { }
    }
}

function Verifier-EtProposerMiseAJour {
    Set-EtatMaj 'Verification en cours...'
    Ecrire-Journal 'Mise a jour : verification sur GitHub...'
    $r = Verifier-MiseAJour
    Ecrire-Journal "Mise a jour : $($r.Message)"
    Set-EtatMaj $r.Message
    if ($r.Etat -ne 'nouvelle') {
        [System.Windows.MessageBox]::Show($r.Message, 'Mise a jour WindowsOptimizer') | Out-Null
        return
    }
    $question = "Nouvelle version disponible.`r`n`r`n" +
        "Ta version : $($r.VersionLocale)`r`n" +
        "Nouvelle version : $($r.VersionDistante)`r`n`r`n" +
        "Si tu acceptes : telechargement depuis GitHub ($($r.Depot)), " +
        "ancienne version gardee dans un dossier backup date, et tes donnees " +
        "sont preservees (sauvegarde-originale.json, benchmarks.json, " +
        "configuration exportee, demarrage-desactive, journal).`r`n`r`n" +
        "Installer maintenant ?"
    $reponse = [System.Windows.MessageBox]::Show(
        $question, 'Mise a jour WindowsOptimizer',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal 'Mise a jour refusee : rien telecharge, rien change.'
        Set-EtatMaj "Mise a jour $($r.VersionDistante) disponible, non installee. Tu gardes la $($r.VersionLocale)."
        return
    }
    $ok = Installer-MiseAJour -Verification $r
    if (-not $ok) {
        [System.Windows.MessageBox]::Show(
            "La mise a jour n'a pas reussi. Ton ancienne version est toujours la, lis le Journal pour le detail.",
            'Mise a jour WindowsOptimizer') | Out-Null
        return
    }
    $relancer = [System.Windows.MessageBox]::Show(
        "Mise a jour installee : $($r.VersionLocale) -> $($r.VersionDistante).`r`n`r`nRelancer WindowsOptimizer maintenant ?",
        'Mise a jour WindowsOptimizer',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Information)
    if ($relancer -eq [System.Windows.MessageBoxResult]::Yes) {
        $lanceur = Join-Path $script:Racine 'src\WindowsOptimizer.WPF\WindowsOptimizer.ps1'
        Start-Process -FilePath 'powershell.exe' -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$lanceur`"")
        Ecrire-Journal 'Mise a jour : relance de la nouvelle version.'
        if ($null -ne $script:Fenetre) { $script:Fenetre.Close() }
    } else {
        Ecrire-Journal 'Mise a jour installee. Ferme et rouvre WindowsOptimizer pour utiliser la nouvelle version.'
    }
}
