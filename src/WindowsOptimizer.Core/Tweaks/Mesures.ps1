# Mesures v4 : benchmark avant/apres, temperatures, reseau, disque, pilotes.
# Lecture seule sauf le fichier temporaire du benchmark (supprime apres)
# et le fichier local benchmarks.json (resultats dates).

# ---------- Benchmark synthetique avant / apres ----------

function Get-FichierBenchmark {
    if ($script:FichierBenchmark) { return $script:FichierBenchmark }
    return (Join-Path $script:Racine 'benchmarks.json')
}

function Lire-Benchmarks {
    $fichier = Get-FichierBenchmark
    if (-not (Test-Path -Path $fichier)) { return @() }
    try {
        $texte = Get-Content -Path $fichier -Raw -Encoding UTF8
        if ([string]::IsNullOrWhiteSpace($texte)) { return @() }
        $objet = $texte | ConvertFrom-Json
        return @($objet)
    } catch {
        return @()
    }
}

function Test-BenchmarkCpu {
    # Calcul chronometre pendant environ 2 secondes.
    # Score = operations par seconde, plus haut = plus rapide.
    $chrono = [System.Diagnostics.Stopwatch]::StartNew()
    $operations = 0
    $resultat = 0.0
    while ($chrono.ElapsedMilliseconds -lt 2000) {
        for ($i = 1; $i -le 5000; $i++) {
            $resultat += [math]::Sqrt($i * 1.37) + [math]::Sin($i)
        }
        $operations += 5000
    }
    $chrono.Stop()
    $secondes = $chrono.Elapsed.TotalSeconds
    if ($secondes -le 0) { $secondes = 0.001 }
    return [math]::Round($operations / $secondes, 0)
}

function Test-BenchmarkMemoire {
    # Allocation + copies d'un gros bloc, mesure en Mo par seconde.
    $taille = 64MB
    $source = New-Object byte[] $taille
    $destination = New-Object byte[] $taille
    $alea = New-Object System.Random
    $alea.NextBytes($source)
    $chrono = [System.Diagnostics.Stopwatch]::StartNew()
    $copies = 0
    while ($chrono.ElapsedMilliseconds -lt 1500) {
        [System.Array]::Copy($source, $destination, $taille)
        $copies++
    }
    $chrono.Stop()
    $secondes = $chrono.Elapsed.TotalSeconds
    if ($secondes -le 0) { $secondes = 0.001 }
    $moParSeconde = ($copies * ($taille / 1MB)) / $secondes
    $source = $null
    $destination = $null
    [System.GC]::Collect()
    return [math]::Round($moParSeconde, 0)
}

function Test-BenchmarkDisque {
    # Ecriture puis lecture d'un fichier temporaire de 64 Mo dans le
    # dossier de l'appli, supprime dans tous les cas.
    $fichier = Join-Path $script:Racine '.benchmark-temporaire.bin'
    $bloc = New-Object byte[] 1MB
    $alea = New-Object System.Random
    $alea.NextBytes($bloc)
    $ecriture = 0
    $lecture = 0
    try {
        $chrono = [System.Diagnostics.Stopwatch]::StartNew()
        $flux = [System.IO.File]::Open($fichier, [System.IO.FileMode]::Create,
            [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        try {
            for ($i = 0; $i -lt 64; $i++) { $flux.Write($bloc, 0, $bloc.Length) }
            $flux.Flush($true)
        } finally { $flux.Dispose() }
        $chrono.Stop()
        $secondes = $chrono.Elapsed.TotalSeconds
        if ($secondes -le 0) { $secondes = 0.001 }
        $ecriture = [math]::Round(64 / $secondes, 0)

        $chrono = [System.Diagnostics.Stopwatch]::StartNew()
        $flux = [System.IO.File]::Open($fichier, [System.IO.FileMode]::Open,
            [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
        try {
            $tampon = New-Object byte[] 1MB
            while ($flux.Read($tampon, 0, $tampon.Length) -gt 0) { }
        } finally { $flux.Dispose() }
        $chrono.Stop()
        $secondes = $chrono.Elapsed.TotalSeconds
        if ($secondes -le 0) { $secondes = 0.001 }
        $lecture = [math]::Round(64 / $secondes, 0)
    } finally {
        Remove-Item -Path $fichier -Force -ErrorAction SilentlyContinue
    }
    return @{ EcritureMoS = $ecriture; LectureMoS = $lecture }
}

function Invoke-BenchmarkComplet {
    $cpu = Test-BenchmarkCpu
    $memoire = Test-BenchmarkMemoire
    $disque = Test-BenchmarkDisque
    $entree = [ordered]@{
        date = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        cpuOperationsParSeconde = $cpu
        memoireMoParSeconde = $memoire
        disqueEcritureMoParSeconde = $disque.EcritureMoS
        disqueLectureMoParSeconde = $disque.LectureMoS
    }
    $tous = @(Lire-Benchmarks)
    $tous += [pscustomobject]$entree
    if ($tous.Count -gt 50) { $tous = @($tous | Select-Object -Last 50) }
    $json = ConvertTo-Json -InputObject @($tous) -Depth 4
    Set-Content -Path (Get-FichierBenchmark) -Value $json -Encoding UTF8
    return [pscustomobject]$entree
}

function Format-Benchmark {
    param($Entree)
    return ("Benchmark du $($Entree.date) :`r`n" +
        "- Processeur : $($Entree.cpuOperationsParSeconde) operations/seconde`r`n" +
        "- Memoire : $($Entree.memoireMoParSeconde) Mo/seconde`r`n" +
        "- Disque ecriture : $($Entree.disqueEcritureMoParSeconde) Mo/seconde`r`n" +
        "- Disque lecture : $($Entree.disqueLectureMoParSeconde) Mo/seconde")
}

function Get-ResumeBenchmark {
    $tous = @(Lire-Benchmarks)
    if ($tous.Count -eq 0) {
        return "Aucun benchmark pour le moment. Lance-en un AVANT tes reglages, puis un autre APRES, et compare."
    }
    $dernier = $tous[$tous.Count - 1]
    return ((Format-Benchmark -Entree $dernier) +
        "`r`n$($tous.Count) resultat(s) enregistre(s) dans benchmarks.json.")
}

function Get-ComparaisonBenchmark {
    $tous = @(Lire-Benchmarks)
    if ($tous.Count -lt 2) {
        return "Il faut au moins 2 benchmarks pour comparer : un avant tes reglages, un apres. Tu en as $($tous.Count)."
    }
    $avant = $tous[0]
    $apres = $tous[$tous.Count - 1]
    $lignes = @("Avant : $($avant.date)", "Apres : $($apres.date)")
    $mesures = @(
        @('Processeur', 'cpuOperationsParSeconde', 'operations/seconde'),
        @('Memoire', 'memoireMoParSeconde', 'Mo/seconde'),
        @('Disque ecriture', 'disqueEcritureMoParSeconde', 'Mo/seconde'),
        @('Disque lecture', 'disqueLectureMoParSeconde', 'Mo/seconde')
    )
    foreach ($m in $mesures) {
        $a = [double]$avant.($m[1])
        $b = [double]$apres.($m[1])
        $pct = 0
        if ($a -gt 0) { $pct = [math]::Round((($b - $a) / $a) * 100, 1) }
        $signe = ''
        if ($pct -gt 0) { $signe = '+' }
        $lignes += "- $($m[0]) : $a -> $b $($m[2]) ($signe$pct %)"
    }
    $lignes += "Moins de 3 % d'ecart = bruit de mesure, pas un vrai changement. Refaire le test dans les memes conditions, applis fermees."
    return ($lignes -join "`r`n")
}

# ---------- Temperatures (lecture seule, souvent indisponibles) ----------

function Get-Temperatures {
    $valeurs = @()
    try {
        $zones = @(Get-CimInstance -Namespace 'root/wmi' `
            -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop)
        foreach ($zone in $zones) {
            # CurrentTemperature est en dixiemes de Kelvin.
            $celsius = [math]::Round(($zone.CurrentTemperature / 10) - 273.15, 0)
            if ($celsius -ge 5 -and $celsius -le 125) {
                $valeurs += $celsius
            }
        }
    } catch { }
    if ($valeurs.Count -eq 0) {
        try {
            $compteur = Get-Counter -Counter '\Thermal Zone Information(*)\Temperature' `
                -ErrorAction Stop
            foreach ($echantillon in $compteur.CounterSamples) {
                $celsius = [math]::Round($echantillon.CookedValue - 273.15, 0)
                if ($celsius -ge 5 -and $celsius -le 125 -and
                    $echantillon.InstanceName -notmatch '_total') {
                    $valeurs += $celsius
                }
            }
        } catch { }
    }
    $conseils = "Conseils : depoussiere le PC eteint et debranche, verifie que les ventilateurs tournent, " +
        "sureleve l'arriere du portable, ne joue pas sur un lit. Pate thermique seulement si tu sais faire " +
        "ou avec quelqu'un qui sait. Un PC qui chauffe trop ralentit tout seul pour se proteger."
    if ($valeurs.Count -eq 0) {
        return ("Temperatures : non disponible sur ce PC.`r`n" +
            "Windows ne donne pas la temperature du processeur ni de la carte graphique sans outil externe, " +
            "et WindowsOptimizer ne telecharge rien. Ce n'est pas un bug.`r`n" + $conseils)
    }
    $max = ($valeurs | Measure-Object -Maximum).Maximum
    $verdict = 'Correct.'
    if ($max -ge 90) { $verdict = 'TROP CHAUD : risque de ralentissement automatique, nettoie et ventile avant de jouer.' }
    elseif ($max -ge 80) { $verdict = 'Chaud : surveille, depoussierage conseille.' }
    elseif ($max -ge 70) { $verdict = 'Un peu chaud, normal en jeu sur portable.' }
    return ("Zone thermique (carte mere, pas le coeur exact du processeur) : " +
        (($valeurs | ForEach-Object { "$_  degresC" }) -join ', ') + ".`r`n" +
        "Maximum : $max  degresC. $verdict`r`n" +
        "Reperes simples : sous 70  degresC tranquille, 80  degresC chaud, 90  degresC et plus trop chaud.`r`n" + $conseils)
}

# ---------- Test reseau (lecture seule) ----------

function Get-PingMoyen {
    param([string]$Cible)
    try {
        $resultats = @(Test-Connection -ComputerName $Cible -Count 3 -ErrorAction Stop)
        $temps = @($resultats | ForEach-Object { $_.ResponseTime } |
            Where-Object { $null -ne $_ })
        if ($temps.Count -eq 0) { return $null }
        return [math]::Round(($temps | Measure-Object -Average).Average, 0)
    } catch {
        return $null
    }
}

function Get-TestReseau {
    $lignes = @()
    $typeConnexion = 'inconnu'
    try {
        $cartes = @(Get-NetAdapter -Physical -ErrorAction Stop |
            Where-Object { $_.Status -eq 'Up' })
        foreach ($carte in $cartes) {
            $media = [string]$carte.PhysicalMediaType
            if ($media -match '802\.11|Wireless|Wi-?Fi') { $typeConnexion = 'Wi-Fi' }
            elseif ($media -match '802\.3|Ethernet') { $typeConnexion = 'Ethernet (cable)' }
            $lignes += "Carte active : $($carte.Name) - $($carte.InterfaceDescription) - $($carte.LinkSpeed) - $typeConnexion"
        }
    } catch { }
    if ($lignes.Count -eq 0) {
        try {
            $cartes = @(Get-CimInstance -ClassName Win32_NetworkAdapter |
                Where-Object { $_.NetEnabled -and $_.PhysicalAdapter })
            foreach ($carte in $cartes) {
                if ($carte.Name -match 'Wi-?Fi|Wireless|802\.11') { $typeConnexion = 'Wi-Fi' }
                elseif ($carte.Name -match 'Ethernet|Realtek|Intel.*I21|Killer') { $typeConnexion = 'Ethernet (cable)' }
                $lignes += "Carte active : $($carte.Name) - $typeConnexion"
            }
        } catch { }
    }
    if ($lignes.Count -eq 0) { $lignes += 'Connexion : type inconnu sur ce PC.' }
    if ($typeConnexion -eq 'Wi-Fi') {
        $lignes += "Tu es en Wi-Fi : un cable Ethernet entre la box et le PC est le meilleur gain reseau, meilleur que tous les tweaks. Sinon rapproche-toi de la box, evite les murs."
    }

    $passerelle = $null
    try {
        $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction Stop |
            Sort-Object -Property RouteMetric | Select-Object -First 1
        if ($null -ne $route -and $route.NextHop -ne '0.0.0.0') {
            $passerelle = [string]$route.NextHop
        }
    } catch { }
    if ([string]::IsNullOrEmpty($passerelle)) {
        try {
            $configs = @(Get-CimInstance -ClassName Win32_NetworkAdapterConfiguration |
                Where-Object { $_.IPEnabled -and $_.DefaultIPGateway })
            if ($configs.Count -gt 0) { $passerelle = [string]$configs[0].DefaultIPGateway[0] }
        } catch { }
    }

    $pingPasserelle = $null
    if (-not [string]::IsNullOrEmpty($passerelle)) {
        $pingPasserelle = Get-PingMoyen -Cible $passerelle
        if ($null -eq $pingPasserelle) {
            $lignes += "Ping vers ta box ($passerelle) : pas de reponse. Certaines box ne repondent pas au ping, ce n'est pas forcement un probleme."
        } else {
            $lignes += "Ping vers ta box ($passerelle) : $pingPasserelle ms"
        }
    } else {
        $lignes += 'Box (passerelle) : introuvable.'
    }
    $ping1 = Get-PingMoyen -Cible '1.1.1.1'
    if ($null -eq $ping1) { $lignes += 'Ping vers 1.1.1.1 (Cloudflare) : pas de reponse.' }
    else { $lignes += "Ping vers 1.1.1.1 (Cloudflare) : $ping1 ms" }
    $ping2 = Get-PingMoyen -Cible '8.8.8.8'
    if ($null -eq $ping2) { $lignes += 'Ping vers 8.8.8.8 (Google) : pas de reponse.' }
    else { $lignes += "Ping vers 8.8.8.8 (Google) : $ping2 ms" }

    if ($null -ne $pingPasserelle -and $pingPasserelle -gt 10) {
        $lignes += "Verdict : le ping vers ta box est deja eleve, le probleme est chez toi (Wi-Fi loin, box occupee). Cable Ethernet d'abord."
    } elseif ($null -ne $ping1 -and $ping1 -le 30) {
        $lignes += "Verdict : connexion propre. Si Fortnite lag, c'est plutot le serveur du jeu ou un telechargement derriere."
    } elseif ($null -ne $ping1 -and $ping1 -gt 80) {
        $lignes += "Verdict : ping internet eleve. Ferme les telechargements/streams pendant le jeu, cable Ethernet, redemarre la box si ca dure."
    } else {
        $lignes += "Verdict : rien d'anormal detecte, ou reponses incompletes. Refaire le test sans telechargement en cours."
    }
    $lignes += "DNS : changer de DNS (option Expert) ne baisse pas le ping en jeu, ca change juste la resolution des noms de sites. Le test ci-dessus ne change rien a ton reseau."
    return ($lignes -join "`r`n")
}

# ---------- Pilotes officiels ----------

$script:UrlsPilotes = @{
    'NVIDIA' = 'https://www.nvidia.com/fr-fr/drivers/'
    'AMD'    = 'https://www.amd.com/fr/support/download/drivers.html'
    'Intel'  = 'https://www.intel.fr/content/www/fr/fr/download-center/home.html'
}

function Open-PagePilote {
    param([string]$Vendeur)
    if (-not $script:UrlsPilotes.ContainsKey($Vendeur)) {
        throw "Vendeur de pilote inconnu : $Vendeur"
    }
    Start-Process $script:UrlsPilotes[$Vendeur]
    return "Page officielle $Vendeur ouverte dans ton navigateur. WindowsOptimizer ne telecharge et n'installe rien tout seul : tu choisis ton modele, tu telecharges, tu installes."
}

function Get-TextePilotes {
    $lignes = @()
    $carte = Get-CartePrincipale
    if ($null -ne $carte) {
        $vendeur = Get-VendeurGpu -Nom $carte.Name
        $pilote = $carte.DriverVersion
        if ([string]::IsNullOrEmpty($pilote)) { $pilote = 'inconnu' }
        $lignes += "Carte graphique : $($carte.Name.Trim()) ($vendeur), pilote $pilote."
        if ($vendeur -in @('NVIDIA', 'AMD', 'Intel')) {
            $lignes += "Bouton conseille pour toi : Pilote $vendeur."
        }
    } else {
        $lignes += 'Carte graphique inconnue.'
    }
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        $lignes += "Processeur : $($cpu.Name.Trim())."
        if ($cpu.Name -match 'Intel') {
            $lignes += 'Pilote chipset : bouton Pilote Intel (page officielle), ou le site de ta carte mere.'
        } elseif ($cpu.Name -match 'AMD|Ryzen') {
            $lignes += 'Pilote chipset : bouton Pilote AMD (page officielle), ou le site de ta carte mere.'
        }
    } catch { }
    $lignes += "Regle d'or : pilotes seulement sur le site officiel du fabricant. Jamais un site de pilotes bizarre, jamais un logiciel qui promet de tout mettre a jour tout seul."
    return ($lignes -join "`r`n")
}

# ---------- Sante du disque (lecture seule) ----------

function Get-SanteDisque {
    $lignes = @()
    try {
        $lecteur = $env:SystemDrive
        $disqueLogique = Get-CimInstance -ClassName Win32_LogicalDisk `
            -Filter "DeviceID='$lecteur'"
        $totalGo = [math]::Round($disqueLogique.Size / 1GB, 1)
        $libreGo = [math]::Round($disqueLogique.FreeSpace / 1GB, 1)
        $pctLibre = 0
        if ($disqueLogique.Size -gt 0) {
            $pctLibre = [math]::Round(($disqueLogique.FreeSpace / $disqueLogique.Size) * 100, 0)
        }
        $lignes += "Disque systeme $lecteur : $libreGo Go libres sur $totalGo Go ($pctLibre % libre)."
        if ($pctLibre -lt 10 -or $libreGo -lt 20) {
            $lignes += "ALERTE : disque presque plein. Windows et les jeux ont besoin de place pour respirer : vise au moins 15 a 20 % libre. Desinstalle un gros jeu ou nettoie les fichiers temporaires ci-dessous."
        } else {
            $lignes += 'Place libre : correcte.'
        }
    } catch {
        $lignes += 'Disque systeme : espace inconnu.'
    }
    $types = @()
    try {
        $physiques = @(Get-PhysicalDisk -ErrorAction Stop)
        foreach ($p in $physiques) {
            $tailleGo = [math]::Round($p.Size / 1GB, 0)
            $lignes += "Disque physique : $($p.FriendlyName) - $($p.MediaType) - $tailleGo Go - sante Windows : $($p.HealthStatus), etat : $($p.OperationalStatus)."
            $types += [string]$p.MediaType
            try {
                $fiabilite = $p | Get-StorageReliabilityCounter -ErrorAction Stop
                $details = @()
                if ($null -ne $fiabilite.Temperature -and $fiabilite.Temperature -gt 0) {
                    $details += "temperature disque $($fiabilite.Temperature)  degresC"
                }
                if ($null -ne $fiabilite.Wear) { $details += "usure $($fiabilite.Wear) %" }
                if ($null -ne $fiabilite.ReadErrorsTotal) { $details += "erreurs lecture $($fiabilite.ReadErrorsTotal)" }
                if ($details.Count -gt 0) {
                    $lignes += '  Details SMART resumes : ' + ($details -join ', ') + '.'
                }
            } catch { }
        }
    } catch {
        $lignes += 'Type SSD/HDD : inconnu sur ce PC (Get-PhysicalDisk indisponible).'
    }
    try {
        $predictions = @(Get-CimInstance -Namespace 'root/wmi' `
            -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)
        foreach ($prediction in $predictions) {
            if ($prediction.PredictFailure) {
                $lignes += 'ALERTE SMART : un disque annonce une panne prochaine. Sauvegarde tes fichiers importants maintenant.'
            }
        }
    } catch { }
    try {
        $sortie = & fsutil behavior query DisableDeleteNotify 2>$null
        $texte = ($sortie -join ' ')
        if ($texte -match 'DisableDeleteNotify\s*=\s*0') {
            $lignes += 'TRIM SSD : active, c''est bien.'
        } elseif ($texte -match 'DisableDeleteNotify\s*=\s*1') {
            $lignes += 'TRIM SSD : desactive. Le bouton Optimiser les lecteurs de Windows peut le remettre en ordre.'
        }
    } catch { }
    if ($types -contains 'SSD') {
        $lignes += "SSD detecte : ne defragmente jamais un SSD, ca l'use pour rien. Windows fait le TRIM tout seul, le bouton ci-dessous ouvre son outil officiel."
    } elseif ($types -contains 'HDD') {
        $lignes += "Disque dur mecanique detecte : un SSD pour Windows et Fortnite serait un des plus gros gains de fluidite au quotidien."
    }
    return ($lignes -join "`r`n")
}
