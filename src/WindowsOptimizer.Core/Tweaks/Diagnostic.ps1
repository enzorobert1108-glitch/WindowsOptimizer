# Lecture seule : infos PC, demarrage, fichiers temporaires.
# ---------- Tableau de bord (lecture seule) ----------

function Get-InfosPC {
    $lignes = @()
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        $lignes += "Windows : $($os.Caption) (version $($os.Version))"
    } catch { $lignes += "Windows : inconnu" }
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        $lignes += "Processeur : $($cpu.Name.Trim())"
    } catch { $lignes += "Processeur : inconnu" }
    try {
        $ram = (Get-CimInstance -ClassName Win32_ComputerSystem).TotalPhysicalMemory
        $ramGo = [math]::Round($ram / 1GB, 1)
        $lignes += "Mémoire RAM : $ramGo Go"
    } catch { $lignes += "Mémoire RAM : inconnue" }
    try {
        $cartes = @(Get-CimInstance -ClassName Win32_VideoController |
            Where-Object { $_.Name -and $_.Name -notmatch 'Basic|Remote' })
        if ($cartes.Count -gt 0) {
            foreach ($carte in $cartes) {
                $pilote = $carte.DriverVersion
                if ([string]::IsNullOrEmpty($pilote)) { $pilote = 'inconnu' }
                $lignes += "Carte graphique : $($carte.Name.Trim()) (pilote $pilote)"
            }
        } else {
            $lignes += "Carte graphique : inconnue"
        }
    } catch { $lignes += "Carte graphique : inconnue" }
    try {
        $lecteur = $env:SystemDrive.TrimEnd(':')
        $disque = Get-PSDrive -Name $lecteur
        $libreGo = [math]::Round($disque.Free / 1GB, 1)
        $lignes += "Disque $($env:SystemDrive) libre : $libreGo Go"
    } catch { $lignes += "Disque libre : inconnu" }
    return ($lignes -join "`r`n")
}

# ---------- Applications au démarrage (lecture seule) ----------

function Get-AppsDemarrage {
    $liste = @()
    $cles = @(
        @{ Chemin = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'; Pour = 'pour toi' },
        @{ Chemin = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run'; Pour = 'pour tout le PC' },
        @{ Chemin = 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Pour = 'pour tout le PC' }
    )
    foreach ($cle in $cles) {
        if (Test-Path -Path $cle.Chemin) {
            $proprietes = Get-ItemProperty -Path $cle.Chemin
            foreach ($propriete in $proprietes.PSObject.Properties) {
                if ($propriete.Name -notmatch '^PS') {
                    $liste += "$($propriete.Name)  ($($cle.Pour))"
                }
            }
        }
    }
    $dossiers = @(
        (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Startup')
    )
    foreach ($dossier in $dossiers) {
        if (Test-Path -Path $dossier) {
            Get-ChildItem -Path $dossier -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -ne 'desktop.ini' } |
                ForEach-Object { $liste += "$($_.BaseName)  (raccourci au démarrage)" }
        }
    }
    if ($liste.Count -eq 0) {
        $liste += "Aucune application trouvée au démarrage."
    }
    return $liste
}

# ---------- Fichiers temporaires de l'utilisateur ----------

function Format-Taille {
    param([double]$Octets)
    if ($Octets -ge 1GB) { return ([math]::Round($Octets / 1GB, 2)).ToString() + ' Go' }
    if ($Octets -ge 1MB) { return ([math]::Round($Octets / 1MB, 1)).ToString() + ' Mo' }
    if ($Octets -ge 1KB) { return ([math]::Round($Octets / 1KB, 0)).ToString() + ' Ko' }
    return ([math]::Round($Octets, 0)).ToString() + ' octets'
}

function Get-TailleTemp {
    $dossierTemp = $env:TEMP
    if ([string]::IsNullOrEmpty($dossierTemp) -or -not (Test-Path -Path $dossierTemp)) {
        return 0
    }
    $mesure = Get-ChildItem -Path $dossierTemp -Recurse -Force -File -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum
    if ($null -eq $mesure -or $null -eq $mesure.Sum) { return 0 }
    return [double]$mesure.Sum
}

function Clear-TempUtilisateur {
    $dossierTemp = [System.IO.Path]::GetFullPath($env:TEMP)
    # Sécurité : on ne touche jamais à la racine d'un disque.
    if ($dossierTemp.Length -le 3) {
        Ecrire-Journal "Nettoyage annulé : le dossier temporaire semble bizarre."
        return
    }
    $tailleAvant = Get-TailleTemp
    $reponse = [System.Windows.MessageBox]::Show(
        ("Nettoyer les fichiers temporaires ?`r`n`r`n" +
         "Taille : " + (Format-Taille -Octets $tailleAvant) + "`r`n" +
         "Seul ton dossier temporaire est touché :`r`n$dossierTemp`r`n`r`n" +
         "Les fichiers en cours d'utilisation sont ignorés."),
        'OptiEnzo',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal "Nettoyage des fichiers temporaires annulé."
        return
    }
    $supprimes = 0
    $ignores = 0
    $enfants = Get-ChildItem -Path $dossierTemp -Force -ErrorAction SilentlyContinue
    foreach ($enfant in $enfants) {
        $cheminComplet = [System.IO.Path]::GetFullPath($enfant.FullName)
        if (-not $cheminComplet.StartsWith($dossierTemp, [System.StringComparison]::OrdinalIgnoreCase)) {
            $ignores++
            continue
        }
        if (($enfant.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            # Lien ou raccourci spécial : on ne touche pas.
            $ignores++
            continue
        }
        try {
            Remove-Item -Path $enfant.FullName -Recurse -Force -ErrorAction Stop
            $supprimes++
        } catch {
            # Fichier en cours d'utilisation : on le laisse tranquille.
            $ignores++
        }
    }
    $tailleApres = Get-TailleTemp
    $libere = $tailleAvant - $tailleApres
    if ($libere -lt 0) { $libere = 0 }
    Ecrire-Journal ("Fichiers temporaires : " + (Format-Taille -Octets $libere) +
        " libérés. Éléments supprimés : $supprimes. Ignorés (en cours d'utilisation) : $ignores.")
}


# ---------- Diagnostic grosses pertes + auto-detection (lecture seule) ----------

function Get-VendeurGpu {
    param([string]$Nom)
    if ($Nom -match 'NVIDIA|GeForce|RTX|GTX') { return 'NVIDIA' }
    if ($Nom -match 'AMD|Radeon|RX \d') { return 'AMD' }
    if ($Nom -match 'Intel|Iris|UHD|Arc') { return 'Intel' }
    return 'Inconnu'
}

function Get-CartePrincipale {
    try {
        $cartes = @(Get-CimInstance -ClassName Win32_VideoController |
            Where-Object { $_.Name -and $_.Name -notmatch 'Basic|Remote' })
        if ($cartes.Count -eq 0) { return $null }
        # La carte qui affiche l'ecran d'abord, sinon la premiere.
        $avecEcran = @($cartes | Where-Object { $_.CurrentHorizontalResolution -gt 0 })
        if ($avecEcran.Count -gt 0) { return $avecEcran[0] }
        return $cartes[0]
    } catch { return $null }
}

function Get-ProcessusLourds {
    $lignes = @()
    try {
        $parRam = Get-Process -ErrorAction SilentlyContinue |
            Sort-Object -Property WorkingSet64 -Descending | Select-Object -First 5
        foreach ($p in $parRam) {
            $mo = [math]::Round($p.WorkingSet64 / 1MB, 0)
            $lignes += "RAM : $($p.ProcessName) - $mo Mo"
        }
    } catch { }
    try {
        $parCpu = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfProc_Process -ErrorAction Stop |
            Where-Object { $_.Name -notin @('_Total', 'Idle') -and $_.PercentProcessorTime -gt 0 } |
            Sort-Object -Property PercentProcessorTime -Descending | Select-Object -First 5
        foreach ($p in $parCpu) {
            $lignes += "CPU : $($p.Name) - $($p.PercentProcessorTime) %"
        }
    } catch {
        try {
            $parCpu = Get-Process -ErrorAction SilentlyContinue |
                Sort-Object -Property CPU -Descending | Select-Object -First 5
            foreach ($p in $parCpu) {
                $sec = [math]::Round([double]$p.CPU, 0)
                $lignes += "CPU (temps total) : $($p.ProcessName) - $sec s"
            }
        } catch { }
    }
    if ($lignes.Count -eq 0) { $lignes += 'Processus lourds : inconnu' }
    return $lignes
}

function Get-EtatVbs {
    # Lecture seule. On ne desactive jamais VBS depuis l'appli.
    try {
        $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' `
            -ClassName Win32_DeviceGuard -ErrorAction Stop
        $statut = [int]$dg.VirtualizationBasedSecurityStatus
        $services = @($dg.SecurityServicesRunning)
        $integrite = ($services -contains 2)
        $texte = switch ($statut) {
            0 { 'VBS : désactivé' }
            1 { 'VBS : activé mais pas en marche' }
            2 { 'VBS : en marche' }
            default { 'VBS : état inconnu' }
        }
        if ($integrite) { $texte += ' - Intégrité de la mémoire : en marche' }
        else { $texte += ' - Intégrité de la mémoire : pas en marche' }
        return @{ Texte = $texte; Actif = ($statut -eq 2 -or $integrite) }
    } catch {
        return @{ Texte = 'VBS / Intégrité de la mémoire : inconnu sur ce PC'; Actif = $false }
    }
}

function Get-DiagnosticComplet {
    $d = New-DiagnosticVide
    $lignes = @()
    $alertes = @()
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem
        $lignes += "Windows : $($os.Caption) (version $($os.Version))"
    } catch { $lignes += 'Windows : inconnu' }
    $cpuNom = 'inconnu'; $coeurs = 0; $threads = 0
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        $cpuNom = $cpu.Name.Trim(); $coeurs = [int]$cpu.NumberOfCores
        $threads = [int]$cpu.NumberOfLogicalProcessors
        $lignes += "Processeur : $cpuNom - $coeurs cœurs / $threads threads"
    } catch { $lignes += 'Processeur : inconnu' }
    try {
        $chassis = @(Get-CimInstance -ClassName Win32_SystemEnclosure |
            Select-Object -ExpandProperty ChassisTypes)
        # 8,9,10,11,14,30,31,32 = portable/tablette selon la norme SMBIOS.
        if (@($chassis | Where-Object { $_ -in @(8, 9, 10, 11, 14, 30, 31, 32) }).Count -gt 0) {
            $d.Portable = $true
            $lignes += 'Type de PC : portable (attention chaleur et batterie)'
        } else {
            $lignes += 'Type de PC : fixe (ou non détecté comme portable)'
        }
    } catch { $lignes += 'Type de PC : inconnu' }
    try {
        $barrettes = @(Get-CimInstance -ClassName Win32_PhysicalMemory)
        $total = ($barrettes | Measure-Object -Property Capacity -Sum).Sum
        $d.RamGo = [math]::Round($total / 1GB, 1)
        $vitesses = @()
        foreach ($b in $barrettes) {
            $v = 0
            if ($b.ConfiguredClockSpeed -gt 0) { $v = [int]$b.ConfiguredClockSpeed }
            elseif ($b.Speed -gt 0) { $v = [int]$b.Speed }
            if ($v -gt 0) { $vitesses += $v }
        }
        if ($vitesses.Count -gt 0) { $d.RamVitesse = ($vitesses | Measure-Object -Minimum).Minimum }
        $lignes += "RAM : $($d.RamGo) Go - $($barrettes.Count) barrette(s) - vitesse actuelle $($d.RamVitesse) MT/s"
        if ($d.RamVitesse -in @(2133, 2400, 2666, 4800)) {
            $alertes += "RAM peut-être lente : $($d.RamVitesse) MT/s, c'est souvent le XMP/EXPO éteint dans le BIOS. Gain mesuré quand on l'active : environ 2 à 15 % selon le jeu, surtout quand le processeur limite. Guide BIOS plus bas."
        }
        if ($d.RamGo -gt 0 -and $d.RamGo -le 16) {
            $alertes += 'RAM de 16 Go ou moins : ferme les applis lourdes derrière le jeu, regarde les processus lourds et le démarrage.'
        }
    } catch { $lignes += 'RAM : inconnue' }
    $carte = Get-CartePrincipale
    if ($null -ne $carte) {
        $d.VendeurGpu = Get-VendeurGpu -Nom $carte.Name
        $pilote = $carte.DriverVersion
        if ([string]::IsNullOrEmpty($pilote)) { $pilote = 'inconnu' }
        $dateTexte = 'date inconnue'
        try {
            if ($null -ne $carte.DriverDate) {
                $datePilote = [datetime]$carte.DriverDate
                $d.PiloteAgeJours = [int]((Get-Date) - $datePilote).TotalDays
                $dateTexte = $datePilote.ToString('dd/MM/yyyy')
                if ($d.PiloteAgeJours -gt 180) {
                    $alertes += "Pilote graphique vieux : $dateTexte. Mets-le à jour sur le site $($d.VendeurGpu), c'est souvent un vrai gain et moins de bugs."
                }
            }
        } catch { }
        $lignes += "Carte graphique : $($carte.Name.Trim()) ($($d.VendeurGpu)) - pilote $pilote du $dateTexte"
        if ($carte.CurrentHorizontalResolution -gt 0) {
            $d.Hz = [int]$carte.CurrentRefreshRate
            $lignes += "Écran : $($carte.CurrentHorizontalResolution) x $($carte.CurrentVerticalResolution) - $($d.Hz) Hz"
            if ($d.Hz -gt 0 -and $d.Hz -le 60) {
                $alertes += "Écran à $($d.Hz) Hz : si ton écran fait 144 ou 240 Hz, tu perds énormément de fluidité. Bouton ci-dessous pour vérifier."
            }
        } else {
            $lignes += 'Écran : résolution/Hz inconnus'
        }
    } else {
        $lignes += 'Carte graphique : inconnue'
    }
    try {
        $lecteur = $env:SystemDrive.TrimEnd(':')
        $disque = Get-PSDrive -Name $lecteur
        $lignes += "Disque $($env:SystemDrive) libre : $([math]::Round($disque.Free / 1GB, 1)) Go"
    } catch { }
    $vbs = Get-EtatVbs
    $d.VbsActif = [bool]$vbs.Actif
    $lignes += $vbs.Texte
    if ($vbs.Actif) {
        $alertes += "VBS / Intégrité de la mémoire actif : coût mesuré jusqu'à environ 5 % en moyenne, plus dans les jeux très processeur, parfois presque rien sur PC récent. C'est un compromis sécurité : OptiEnzo ne le coupe pas, le bouton Sécurité Windows te laisse décider toi-même."
    }
    if (-not (Test-ModeJeuActif)) { $alertes += 'Mode Jeu Windows désactivé.' }
    if (-not (Test-CaptureDesactivee)) { $alertes += 'Capture en arrière-plan activée : elle peut coûter un peu de fluidité.' }
    if (-not (Test-PlanPerformances)) { $alertes += "Plan d'alimentation pas en performances : le processeur peut se reposer pendant le jeu." }
    if (-not (Test-SourisSansAcceleration)) { $alertes += 'Accélération souris activée : vise moins droit dans les jeux.' }
    $d.ProcessusLourds = @(Get-ProcessusLourds)
    $lignes += 'Processus les plus lourds en ce moment :'
    foreach ($p in $d.ProcessusLourds) { $lignes += "  $p" }
    $lignes += "Note : si SearchIndexer ou l'indexation Windows travaille derrière, ça peut créer des micro-saccades. Laisse-le finir ou ferme les gros téléchargements pendant le jeu."
    if ($alertes.Count -eq 0) { $alertes += 'Aucune grosse perte détectée. Ton PC a l''air bien réglé.' }
    $d.Resume = ($lignes -join "`r`n")
    $d.Alertes = $alertes
    return $d
}

function Get-EtatNvidia {
    $carte = Get-CartePrincipale
    if ($null -eq $carte) { return 'Carte graphique inconnue. Si tu as une NVIDIA, ouvre le panneau avec le bouton.' }
    $vendeur = Get-VendeurGpu -Nom $carte.Name
    $pilote = $carte.DriverVersion
    if ([string]::IsNullOrEmpty($pilote)) { $pilote = 'inconnu' }
    if ($vendeur -eq 'NVIDIA') {
        return "Carte NVIDIA détectée : $($carte.Name.Trim()) - pilote $pilote. Fais la liste ci-dessous dans le panneau NVIDIA, ça prend 2 minutes."
    }
    if ($vendeur -eq 'AMD') {
        return "Carte AMD détectée : $($carte.Name.Trim()) - pilote $pilote. Équivalent AMD : logiciel AMD Adrenalin, Anti-Lag activé, Radeon Boost désactivé pour Fortnite, filtrage de texture = Performance, VSync désactivée dans le jeu. OptiEnzo ne force rien dans le pilote AMD."
    }
    if ($vendeur -eq 'Intel') {
        return "Carte Intel détectée : $($carte.Name.Trim()) - pilote $pilote. Équivalent Intel : Intel Graphics Software, mode performances, VSync désactivée dans le jeu. OptiEnzo ne force rien dans le pilote Intel."
    }
    return "Carte détectée : $($carte.Name.Trim()) - pilote $pilote. Vendeur non reconnu, la liste NVIDIA ne s'applique que si c'est une NVIDIA."
}

function Open-PanneauNvidia {
    $chemins = @(
        (Join-Path $env:ProgramFiles 'NVIDIA Corporation\Control Panel Client\nvcplui.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'NVIDIA Corporation\Control Panel Client\nvcplui.exe'),
        (Join-Path $env:SystemRoot 'System32\nvcplui.exe')
    )
    foreach ($c in $chemins) {
        if ($c -and (Test-Path -Path $c)) {
            Start-Process -FilePath $c
            return 'Panneau de configuration NVIDIA ouvert. Va dans Gérer les paramètres 3D, puis Paramètres globaux.'
        }
    }
    try {
        Start-Process 'shell:AppsFolder\NVIDIACorp.NVIDIAControlPanel_56jybvy8sckqj!NVIDIACorp.NVIDIAControlPanel'
        return "Panneau NVIDIA demandé à Windows. S'il ne s'ouvre pas, cherche « Panneau de configuration NVIDIA » ou l'app NVIDIA dans le menu Démarrer."
    } catch {
        return "Panneau NVIDIA introuvable automatiquement. Cherche « Panneau de configuration NVIDIA » ou l'app NVIDIA dans le menu Démarrer. OptiEnzo ne télécharge aucun outil externe."
    }
}
