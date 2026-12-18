# Branchements des boutons.
$script:BtnActualiser.Add_Click({
    Actualiser-Infos
    Actualiser-Etats
    Ecrire-Journal 'Infos actualisees.'
})

$script:BtnPoint.Add_Click({
    try {
        New-PointRestauration | Out-Null
    } catch {
        Ecrire-Journal "Point de restauration : probleme. $($_.Exception.Message)"
    }
})

$script:BtnOptiFortnite.Add_Click({
    try {
        Appliquer-OptiFortnite
    } catch {
        Ecrire-Journal "Opti Fortnite : probleme. $($_.Exception.Message)"
    }
})

$script:BtnAppliquer.Add_Click({
    Appliquer-Reglages
})

$script:BtnToutRemettre.Add_Click({
    try {
        [void](Restore-ToutCommeAvant)
    } catch {
        Ecrire-Journal "Remise comme avant : probleme. $($_.Exception.Message)"
    }
    Actualiser-Etats
})

$script:BtnGestionnaire.Add_Click({
    try {
        Start-Process -FilePath 'taskmgr.exe' -ArgumentList '/0', '/startup'
        Ecrire-Journal "Gestionnaire des taches ouvert. Onglet Demarrage : choisis toi-meme quoi couper."
    } catch {
        try {
            Start-Process -FilePath 'taskmgr.exe'
            Ecrire-Journal "Gestionnaire des taches ouvert. Clique sur l'onglet Demarrage ou Applications de demarrage."
        } catch {
            Ecrire-Journal "Impossible d'ouvrir le Gestionnaire des taches."
        }
    }
})

$script:BtnNettoyerTemp.Add_Click({
    try {
        Clear-TempUtilisateur
    } catch {
        Ecrire-Journal "Nettoyage : probleme. $($_.Exception.Message)"
    }
    $taille = Get-TailleTemp
    $script:TxtTemp.Text = 'Taille de tes fichiers temporaires : ' + (Format-Taille -Octets $taille)
})


$script:BtnDetecter.Add_Click({
    try { Detecter-PC } catch { Ecrire-Journal "Detection : probleme. $($_.Exception.Message)" }
})

$script:BtnActualiserDiagnostic.Add_Click({
    try {
        [void](Actualiser-Diagnostic)
        Ecrire-Journal 'Diagnostic relance (lecture seule).'
    } catch { Ecrire-Journal "Diagnostic : probleme. $($_.Exception.Message)" }
})

$script:BtnAffichageAvance.Add_Click({
    try {
        Start-Process 'ms-settings:display-advanced'
        Ecrire-Journal 'Affichage avance ouvert : verifie que les Hz sont au maximum de ton ecran.'
    } catch {
        try { Start-Process 'ms-settings:display' } catch { }
        Ecrire-Journal 'Ouvre Parametres, Systeme, Ecran, Affichage avance, et mets les Hz au maximum.'
    }
})

$script:BtnSecuriteWindows.Add_Click({
    try {
        Start-Process 'ms-settings:windowsdefender'
        Ecrire-Journal 'Securite Windows ouverte. VBS/Integrite memoire : c''est toi qui decides, WindowsOptimizer ne le coupe pas.'
    } catch {
        try { Start-Process 'windowsdefender:' } catch { }
        Ecrire-Journal 'Cherche " Securite Windows " dans le menu Demarrer, puis Securite des appareils, Isolation du noyau.'
    }
})

$script:BtnAppliquerAvance.Add_Click({
    try { Appliquer-Avance } catch { Ecrire-Journal "Avance : probleme. $($_.Exception.Message)" }
})

$script:BtnParametresGraphiques.Add_Click({
    try {
        Start-Process 'ms-settings:display-advancedgraphics'
        Ecrire-Journal 'Parametres graphiques ouverts : optimisations jeux fenetres, et Fortnite en Haute performance si tu le vois.'
    } catch {
        try { Start-Process 'ms-settings:display' } catch { }
        Ecrire-Journal 'Ouvre Parametres, Systeme, Ecran, Graphiques.'
    }
})

$script:BtnPanneauNvidia.Add_Click({
    try { Ecrire-Journal (Open-PanneauNvidia) }
    catch { Ecrire-Journal "Panneau NVIDIA : probleme. $($_.Exception.Message)" }
})

$script:BtnCopierNvidia.Add_Click({
    try {
        Set-Clipboard -Value $script:TexteNvidia
        Ecrire-Journal 'Liste NVIDIA copiee. Colle-la ou tu veux avec Ctrl+V.'
    } catch { Ecrire-Journal "Copie impossible : $($_.Exception.Message)" }
})

$script:BtnPiloteChipset.Add_Click({
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        if ($cpu.Name -match 'Intel') {
            Ecrire-Journal (Open-PagePilote -Vendeur 'Intel')
            Ecrire-Journal 'Pilote chipset Intel : page officielle ouverte. Le site de ta carte mere est aussi une source officielle.'
        } elseif ($cpu.Name -match 'AMD|Ryzen') {
            Ecrire-Journal (Open-PagePilote -Vendeur 'AMD')
            Ecrire-Journal 'Pilote chipset AMD : page officielle ouverte. Le site de ta carte mere est aussi une source officielle.'
        } else {
            [System.Windows.MessageBox]::Show(
                "Processeur non reconnu.`r`n`r`nPrends le pilote chipset seulement sur le site officiel du fabricant de ton processeur ou de ta carte mere. Jamais sur un site de pilotes bizarre.",
                'Pilote chipset') | Out-Null
        }
    } catch {
        Ecrire-Journal "Pilote chipset : probleme. $($_.Exception.Message)"
    }
})

$script:BtnAppliquerExpert.Add_Click({
    try { Appliquer-Expert } catch { Ecrire-Journal "Expert : probleme. $($_.Exception.Message)" }
})

# ---------- Mesures v4 ----------
$script:BtnBenchmark.Add_Click({
    try { Lancer-Benchmark } catch { Ecrire-Journal "Benchmark : probleme. $($_.Exception.Message)" }
})

$script:BtnComparerBenchmark.Add_Click({
    try { Comparer-Benchmark } catch { Ecrire-Journal "Comparaison benchmark : probleme. $($_.Exception.Message)" }
})

$script:BtnTemperatures.Add_Click({
    try { Actualiser-Temperatures } catch { Ecrire-Journal "Temperatures : probleme. $($_.Exception.Message)" }
})

$script:BtnTestReseau.Add_Click({
    try { Lancer-TestReseau } catch { Ecrire-Journal "Test reseau : probleme. $($_.Exception.Message)" }
})

$script:BtnPiloteNvidia.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'NVIDIA') }
    catch { Ecrire-Journal "Page pilote NVIDIA : probleme. $($_.Exception.Message)" }
})

$script:BtnPiloteAmd.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'AMD') }
    catch { Ecrire-Journal "Page pilote AMD : probleme. $($_.Exception.Message)" }
})

$script:BtnPiloteIntel.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'Intel') }
    catch { Ecrire-Journal "Page pilote Intel : probleme. $($_.Exception.Message)" }
})

$script:BtnSanteDisque.Add_Click({
    try { Actualiser-SanteDisque } catch { Ecrire-Journal "Sante du disque : probleme. $($_.Exception.Message)" }
})

$script:BtnOptimiserDisque.Add_Click({
    try {
        Start-Process -FilePath 'dfrgui.exe'
        Ecrire-Journal "Outil Windows Optimiser les lecteurs ouvert : TRIM pour les SSD, defragmentation seulement pour les disques durs. Ne defragmente jamais un SSD."
    } catch {
        Ecrire-Journal "Impossible d'ouvrir l'outil Windows. Cherche " Defragmenter et optimiser les lecteurs " dans le menu Demarrer."
    }
})

$script:BtnDesactiverDemarrage.Add_Click({
    try { Desactiver-DemarrageSelection } catch { Ecrire-Journal "Demarrage : probleme. $($_.Exception.Message)" }
})

$script:BtnReactiverDemarrage.Add_Click({
    try { Reactiver-DemarrageSelection } catch { Ecrire-Journal "Demarrage : probleme. $($_.Exception.Message)" }
})

# ---------- Profils et configuration v5 ----------
$script:BtnProfilCompetitive.Add_Click({
    try { Appliquer-Profil -Id 'competitive' } catch { Ecrire-Journal "Profil Competitive : probleme. $($_.Exception.Message)" }
})

$script:BtnProfilDebloat.Add_Click({
    try { Appliquer-Profil -Id 'debloat-leger' } catch { Ecrire-Journal "Profil Debloat leger : probleme. $($_.Exception.Message)" }
})

$script:BtnExporterConfig.Add_Click({
    try { Exporter-Configuration } catch { Ecrire-Journal "Export configuration : probleme. $($_.Exception.Message)" }
})

$script:BtnImporterConfig.Add_Click({
    try { Importer-Configuration } catch { Ecrire-Journal "Import configuration : probleme. $($_.Exception.Message)" }
})

# ---------- Mise a jour GitHub v5.1 ----------
$script:BtnVerifierMaj.Add_Click({
    try { Verifier-EtProposerMiseAJour } catch { Ecrire-Journal "Mise a jour : probleme. $($_.Exception.Message)" }
})
