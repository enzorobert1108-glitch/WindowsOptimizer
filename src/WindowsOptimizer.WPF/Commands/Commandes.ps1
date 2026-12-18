# Branchements des boutons.
$script:BtnActualiser.Add_Click({
    Actualiser-Infos
    Actualiser-Etats
    Ecrire-Journal 'Infos actualisées.'
})

$script:BtnPoint.Add_Click({
    try {
        New-PointRestauration | Out-Null
    } catch {
        Ecrire-Journal "Point de restauration : problème. $($_.Exception.Message)"
    }
})

$script:BtnOptiFortnite.Add_Click({
    try {
        Appliquer-OptiFortnite
    } catch {
        Ecrire-Journal "Opti Fortnite : problème. $($_.Exception.Message)"
    }
})

$script:BtnAppliquer.Add_Click({
    Appliquer-Reglages
})

$script:BtnToutRemettre.Add_Click({
    try {
        [void](Restore-ToutCommeAvant)
    } catch {
        Ecrire-Journal "Remise comme avant : problème. $($_.Exception.Message)"
    }
    Actualiser-Etats
})

$script:BtnGestionnaire.Add_Click({
    try {
        Start-Process -FilePath 'taskmgr.exe' -ArgumentList '/0', '/startup'
        Ecrire-Journal "Gestionnaire des tâches ouvert. Onglet Démarrage : choisis toi-même quoi couper."
    } catch {
        try {
            Start-Process -FilePath 'taskmgr.exe'
            Ecrire-Journal "Gestionnaire des tâches ouvert. Clique sur l'onglet Démarrage ou Applications de démarrage."
        } catch {
            Ecrire-Journal "Impossible d'ouvrir le Gestionnaire des tâches."
        }
    }
})

$script:BtnNettoyerTemp.Add_Click({
    try {
        Clear-TempUtilisateur
    } catch {
        Ecrire-Journal "Nettoyage : problème. $($_.Exception.Message)"
    }
    $taille = Get-TailleTemp
    $script:TxtTemp.Text = 'Taille de tes fichiers temporaires : ' + (Format-Taille -Octets $taille)
})


$script:BtnDetecter.Add_Click({
    try { Detecter-PC } catch { Ecrire-Journal "Détection : problème. $($_.Exception.Message)" }
})

$script:BtnActualiserDiagnostic.Add_Click({
    try {
        [void](Actualiser-Diagnostic)
        Ecrire-Journal 'Diagnostic relancé (lecture seule).'
    } catch { Ecrire-Journal "Diagnostic : problème. $($_.Exception.Message)" }
})

$script:BtnAffichageAvance.Add_Click({
    try {
        Start-Process 'ms-settings:display-advanced'
        Ecrire-Journal 'Affichage avancé ouvert : vérifie que les Hz sont au maximum de ton écran.'
    } catch {
        try { Start-Process 'ms-settings:display' } catch { }
        Ecrire-Journal 'Ouvre Paramètres, Système, Écran, Affichage avancé, et mets les Hz au maximum.'
    }
})

$script:BtnSecuriteWindows.Add_Click({
    try {
        Start-Process 'ms-settings:windowsdefender'
        Ecrire-Journal 'Sécurité Windows ouverte. VBS/Intégrité mémoire : c''est toi qui décides, OptiEnzo ne le coupe pas.'
    } catch {
        try { Start-Process 'windowsdefender:' } catch { }
        Ecrire-Journal 'Cherche « Sécurité Windows » dans le menu Démarrer, puis Sécurité des appareils, Isolation du noyau.'
    }
})

$script:BtnAppliquerAvance.Add_Click({
    try { Appliquer-Avance } catch { Ecrire-Journal "Avancé : problème. $($_.Exception.Message)" }
})

$script:BtnParametresGraphiques.Add_Click({
    try {
        Start-Process 'ms-settings:display-advancedgraphics'
        Ecrire-Journal 'Paramètres graphiques ouverts : optimisations jeux fenêtrés, et Fortnite en Haute performance si tu le vois.'
    } catch {
        try { Start-Process 'ms-settings:display' } catch { }
        Ecrire-Journal 'Ouvre Paramètres, Système, Écran, Graphiques.'
    }
})

$script:BtnPanneauNvidia.Add_Click({
    try { Ecrire-Journal (Open-PanneauNvidia) }
    catch { Ecrire-Journal "Panneau NVIDIA : problème. $($_.Exception.Message)" }
})

$script:BtnCopierNvidia.Add_Click({
    try {
        Set-Clipboard -Value $script:TexteNvidia
        Ecrire-Journal 'Liste NVIDIA copiée. Colle-la où tu veux avec Ctrl+V.'
    } catch { Ecrire-Journal "Copie impossible : $($_.Exception.Message)" }
})

$script:BtnPiloteChipset.Add_Click({
    try {
        $cpu = Get-CimInstance -ClassName Win32_Processor | Select-Object -First 1
        if ($cpu.Name -match 'Intel') {
            Ecrire-Journal (Open-PagePilote -Vendeur 'Intel')
            Ecrire-Journal 'Pilote chipset Intel : page officielle ouverte. Le site de ta carte mère est aussi une source officielle.'
        } elseif ($cpu.Name -match 'AMD|Ryzen') {
            Ecrire-Journal (Open-PagePilote -Vendeur 'AMD')
            Ecrire-Journal 'Pilote chipset AMD : page officielle ouverte. Le site de ta carte mère est aussi une source officielle.'
        } else {
            [System.Windows.MessageBox]::Show(
                "Processeur non reconnu.`r`n`r`nPrends le pilote chipset seulement sur le site officiel du fabricant de ton processeur ou de ta carte mère. Jamais sur un site de pilotes bizarre.",
                'Pilote chipset') | Out-Null
        }
    } catch {
        Ecrire-Journal "Pilote chipset : problème. $($_.Exception.Message)"
    }
})

$script:BtnAppliquerExpert.Add_Click({
    try { Appliquer-Expert } catch { Ecrire-Journal "Expert : problème. $($_.Exception.Message)" }
})

# ---------- Mesures v4 ----------
$script:BtnBenchmark.Add_Click({
    try { Lancer-Benchmark } catch { Ecrire-Journal "Benchmark : problème. $($_.Exception.Message)" }
})

$script:BtnComparerBenchmark.Add_Click({
    try { Comparer-Benchmark } catch { Ecrire-Journal "Comparaison benchmark : problème. $($_.Exception.Message)" }
})

$script:BtnTemperatures.Add_Click({
    try { Actualiser-Temperatures } catch { Ecrire-Journal "Températures : problème. $($_.Exception.Message)" }
})

$script:BtnTestReseau.Add_Click({
    try { Lancer-TestReseau } catch { Ecrire-Journal "Test réseau : problème. $($_.Exception.Message)" }
})

$script:BtnPiloteNvidia.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'NVIDIA') }
    catch { Ecrire-Journal "Page pilote NVIDIA : problème. $($_.Exception.Message)" }
})

$script:BtnPiloteAmd.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'AMD') }
    catch { Ecrire-Journal "Page pilote AMD : problème. $($_.Exception.Message)" }
})

$script:BtnPiloteIntel.Add_Click({
    try { Ecrire-Journal (Open-PagePilote -Vendeur 'Intel') }
    catch { Ecrire-Journal "Page pilote Intel : problème. $($_.Exception.Message)" }
})

$script:BtnSanteDisque.Add_Click({
    try { Actualiser-SanteDisque } catch { Ecrire-Journal "Santé du disque : problème. $($_.Exception.Message)" }
})

$script:BtnOptimiserDisque.Add_Click({
    try {
        Start-Process -FilePath 'dfrgui.exe'
        Ecrire-Journal "Outil Windows Optimiser les lecteurs ouvert : TRIM pour les SSD, défragmentation seulement pour les disques durs. Ne défragmente jamais un SSD."
    } catch {
        Ecrire-Journal "Impossible d'ouvrir l'outil Windows. Cherche « Défragmenter et optimiser les lecteurs » dans le menu Démarrer."
    }
})

$script:BtnDesactiverDemarrage.Add_Click({
    try { Desactiver-DemarrageSelection } catch { Ecrire-Journal "Démarrage : problème. $($_.Exception.Message)" }
})

$script:BtnReactiverDemarrage.Add_Click({
    try { Reactiver-DemarrageSelection } catch { Ecrire-Journal "Démarrage : problème. $($_.Exception.Message)" }
})

# ---------- Profils et configuration v5 ----------
$script:BtnProfilCompetitive.Add_Click({
    try { Appliquer-Profil -Id 'competitive' } catch { Ecrire-Journal "Profil Competitive : problème. $($_.Exception.Message)" }
})

$script:BtnProfilDebloat.Add_Click({
    try { Appliquer-Profil -Id 'debloat-leger' } catch { Ecrire-Journal "Profil Debloat léger : problème. $($_.Exception.Message)" }
})

$script:BtnExporterConfig.Add_Click({
    try { Exporter-Configuration } catch { Ecrire-Journal "Export configuration : problème. $($_.Exception.Message)" }
})

$script:BtnImporterConfig.Add_Click({
    try { Importer-Configuration } catch { Ecrire-Journal "Import configuration : problème. $($_.Exception.Message)" }
})

# ---------- Mise a jour GitHub v5.1 ----------
$script:BtnVerifierMaj.Add_Click({
    try { Verifier-EtProposerMiseAJour } catch { Ecrire-Journal "Mise à jour : problème. $($_.Exception.Message)" }
})
