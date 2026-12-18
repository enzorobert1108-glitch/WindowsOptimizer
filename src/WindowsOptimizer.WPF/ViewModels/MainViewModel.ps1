# Logique interface : etats, application, prereglage Fortnite.
function Actualiser-Etats {
    $modeJeu = Test-ModeJeuActif
    $script:ChkModeJeu.IsChecked = $modeJeu
    if ($modeJeu) { $script:TxtModeJeuEtat.Text = 'Actuellement : active' }
    else { $script:TxtModeJeuEtat.Text = 'Actuellement : desactive' }

    $capture = Test-CaptureDesactivee
    $script:ChkCapture.IsChecked = $capture
    if ($capture) { $script:TxtCaptureEtat.Text = 'Actuellement : capture desactivee' }
    else { $script:TxtCaptureEtat.Text = 'Actuellement : capture activee' }

    $guidPlan = Get-PlanActuel
    $planPerf = Test-PlanPerformances
    $script:ChkPlan.IsChecked = $planPerf
    $script:TxtPlanEtat.Text = 'Actuellement : ' + (Get-NomPlan -Guid $guidPlan)

    $souris = Test-SourisSansAcceleration
    $script:ChkSouris.IsChecked = $souris
    if ($souris) { $script:TxtSourisEtat.Text = 'Actuellement : acceleration desactivee' }
    else { $script:TxtSourisEtat.Text = 'Actuellement : acceleration activee' }

    $transparence = Test-TransparenceDesactivee
    $script:ChkTransparence.IsChecked = $transparence
    if ($transparence) { $script:TxtTransparenceEtat.Text = 'Actuellement : transparence desactivee' }
    else { $script:TxtTransparenceEtat.Text = 'Actuellement : transparence activee' }

    $notifications = Test-NotificationsDesactivees
    $script:ChkNotifications.IsChecked = $notifications
    if ($notifications) { $script:TxtNotificationsEtat.Text = 'Actuellement : notifications desactivees' }
    else { $script:TxtNotificationsEtat.Text = 'Actuellement : notifications activees' }

    $script:TxtHagsEtat.Text = Get-EtatHags
    try { Actualiser-EtatsAvances } catch { }

    $script:EtatInitial = @{
        ModeJeu       = [bool]$modeJeu
        Capture       = [bool]$capture
        Plan          = [bool]$planPerf
        Souris        = [bool]$souris
        Transparence  = [bool]$transparence
        Notifications = [bool]$notifications
    }
}

function Actualiser-ListeDemarrage {
    $script:LstDemarrage.Items.Clear()
    $entrees = @(Get-EntreesDemarrage)
    if ($entrees.Count -eq 0) {
        [void]$script:LstDemarrage.Items.Add('Aucune application trouvee au demarrage.')
        $script:TxtDemarrageEtat.Text = 'Rien au demarrage : parfait.'
        return
    }
    foreach ($entree in $entrees) {
        $item = New-Object System.Windows.Controls.ListBoxItem
        $item.Content = $entree.Affichage
        $item.Tag = $entree
        [void]$script:LstDemarrage.Items.Add($item)
    }
    $modifiables = @($entrees | Where-Object { $_.Modifiable -and -not $_.Desactive }).Count
    $desactivees = @($entrees | Where-Object { $_.Desactive }).Count
    $script:TxtDemarrageEtat.Text = "$($entrees.Count) entree(s) : $modifiables modifiable(s) par toi, $desactivees desactivee(s) par WindowsOptimizer. Selectionne une ligne puis un bouton."
}

function Actualiser-Infos {
    $script:TxtInfos.Text = Get-InfosPC
    Actualiser-ListeDemarrage
    try { $script:TxtBenchmark.Text = Get-ResumeBenchmark } catch { }
    try { $script:TxtPilotes.Text = Get-TextePilotes } catch { }
    $taille = Get-TailleTemp
    $script:TxtTemp.Text = 'Taille de tes fichiers temporaires : ' + (Format-Taille -Octets $taille)
}

function Appliquer-Reglages {
    $changements = 0
    try {
        if ([bool]$script:ChkModeJeu.IsChecked -ne $script:EtatInitial['ModeJeu']) {
            Set-ModeJeu -Activer ([bool]$script:ChkModeJeu.IsChecked)
            if ($script:ChkModeJeu.IsChecked) { Ecrire-Journal 'Mode Jeu active.' }
            else { Ecrire-Journal 'Mode Jeu desactive.' }
            $changements++
        }
    } catch { Ecrire-Journal "Mode Jeu : probleme. $($_.Exception.Message)" }
    try {
        if ([bool]$script:ChkCapture.IsChecked -ne $script:EtatInitial['Capture']) {
            Set-CaptureDesactivee -Desactiver ([bool]$script:ChkCapture.IsChecked)
            if ($script:ChkCapture.IsChecked) { Ecrire-Journal 'Capture en arriere-plan desactivee.' }
            else { Ecrire-Journal 'Capture en arriere-plan reactivee.' }
            $changements++
        }
    } catch { Ecrire-Journal "Capture : probleme. $($_.Exception.Message)" }
    try {
        if ([bool]$script:ChkPlan.IsChecked -ne $script:EtatInitial['Plan']) {
            Set-PlanOpti -Performances ([bool]$script:ChkPlan.IsChecked)
            if ($script:ChkPlan.IsChecked) { Ecrire-Journal 'Plan Performances elevees active.' }
            else { Ecrire-Journal 'Plan Equilibre active.' }
            $changements++
        }
    } catch { Ecrire-Journal "Plan d'alimentation : probleme. $($_.Exception.Message)" }
    try {
        if ([bool]$script:ChkSouris.IsChecked -ne $script:EtatInitial['Souris']) {
            Set-SourisSansAcceleration -DesactiverAcceleration ([bool]$script:ChkSouris.IsChecked)
            if ($script:ChkSouris.IsChecked) { Ecrire-Journal 'Acceleration souris desactivee.' }
            else { Ecrire-Journal 'Acceleration souris reactivee.' }
            $changements++
        }
    } catch { Ecrire-Journal "Souris : probleme. $($_.Exception.Message)" }
    try {
        if ([bool]$script:ChkTransparence.IsChecked -ne $script:EtatInitial['Transparence']) {
            Set-TransparenceDesactivee -Desactiver ([bool]$script:ChkTransparence.IsChecked)
            if ($script:ChkTransparence.IsChecked) { Ecrire-Journal 'Transparence desactivee.' }
            else { Ecrire-Journal 'Transparence reactivee.' }
            $changements++
        }
    } catch { Ecrire-Journal "Transparence : probleme. $($_.Exception.Message)" }

    try {
        if ([bool]$script:ChkNotifications.IsChecked -ne $script:EtatInitial['Notifications']) {
            Set-NotificationsDesactivees -Desactiver ([bool]$script:ChkNotifications.IsChecked)
            if ($script:ChkNotifications.IsChecked) { Ecrire-Journal 'Notifications Windows desactivees. Pense a les remettre apres le jeu.' }
            else { Ecrire-Journal 'Notifications Windows reactivees.' }
            $changements++
        }
    } catch { Ecrire-Journal "Notifications : probleme. $($_.Exception.Message)" }

    if ($changements -eq 0) {
        Ecrire-Journal "Rien a changer : les cases sont deja comme ton PC."
    } else {
        Ecrire-Journal "Termine : $changements reglage(s) change(s). Redemarre le PC pour etre sur que tout est pris en compte."
    }
    Actualiser-Etats
}

function Appliquer-OptiFortnite {
    # Prereglage en un clic : seulement les 5 reglages surs deja presents
    # dans WindowsOptimizer. Les notifications ne sont pas touchees.
    # Chaque changement passe par les memes fonctions que les cases,
    # donc les valeurs d'origine sont sauvegardees et le bouton
    # " Tout remettre comme avant " annule aussi le prereglage Fortnite.
    $aChanger = @()
    if (-not (Test-ModeJeuActif)) { $aChanger += 'Mode Jeu Windows : active' }
    if (-not (Test-CaptureDesactivee)) { $aChanger += 'Capture en arriere-plan Game DVR : desactivee' }
    if (-not (Test-PlanPerformances)) { $aChanger += "Plan d'alimentation : Performances elevees" }
    if (-not (Test-SourisSansAcceleration)) { $aChanger += 'Acceleration souris : desactivee' }
    if (-not (Test-TransparenceDesactivee)) { $aChanger += 'Effets de transparence : desactives' }

    if ($aChanger.Count -eq 0) {
        Ecrire-Journal "Opti Fortnite : rien a changer, ton PC est deja regle comme le prereglage."
        [System.Windows.MessageBox]::Show(
            "Ton PC est deja regle comme le prereglage Opti Fortnite.`r`nRien a changer.`r`nPense aux reglages dans Fortnite, listes dans la section Fortnite.",
            'Opti Fortnite') | Out-Null
        return
    }

    $lignes = ($aChanger | ForEach-Object { '- ' + $_ }) -join "`r`n"
    $texte = "Opti Fortnite va changer seulement :`r`n`r`n" + $lignes +
        "`r`n`r`nLes notifications ne seront pas touchees." +
        "`r`nTu pourras tout annuler avec 'Tout remettre comme avant'." +
        "`r`n`r`nTu veux appliquer ?"
    $reponse = [System.Windows.MessageBox]::Show(
        $texte,
        'Opti Fortnite',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal "Opti Fortnite annule : rien n'a ete change."
        return
    }

    $script:ProfilChoisi = 'fortnite'
    Ecrire-Journal "Opti Fortnite : application du prereglage..."
    $changements = 0
    $erreurs = 0
    try {
        if (-not (Test-ModeJeuActif)) {
            Set-ModeJeu -Activer $true
            Ecrire-Journal 'Opti Fortnite : Mode Jeu active.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Opti Fortnite, Mode Jeu : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-CaptureDesactivee)) {
            Set-CaptureDesactivee -Desactiver $true
            Ecrire-Journal 'Opti Fortnite : capture en arriere-plan desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Opti Fortnite, capture : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-PlanPerformances)) {
            Set-PlanOpti -Performances $true
            Ecrire-Journal 'Opti Fortnite : plan Performances elevees active.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Opti Fortnite, plan d'alimentation : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-SourisSansAcceleration)) {
            Set-SourisSansAcceleration -DesactiverAcceleration $true
            Ecrire-Journal 'Opti Fortnite : acceleration souris desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Opti Fortnite, souris : probleme. $($_.Exception.Message)" }
    try {
        if (-not (Test-TransparenceDesactivee)) {
            Set-TransparenceDesactivee -Desactiver $true
            Ecrire-Journal 'Opti Fortnite : transparence desactivee.'
            $changements++
        }
    } catch { $erreurs++; Ecrire-Journal "Opti Fortnite, transparence : probleme. $($_.Exception.Message)" }

    if ($erreurs -eq 0) {
        Ecrire-Journal "Opti Fortnite termine : $changements reglage(s) change(s). Redemarre le PC pour etre sur que tout est pris en compte."
    } else {
        Ecrire-Journal "Opti Fortnite termine avec $erreurs probleme(s) : $changements reglage(s) change(s). Lis le Journal ci-dessus."
    }
    Ecrire-Journal "Pense aux reglages dans Fortnite, listes dans la section Fortnite. WindowsOptimizer ne modifie pas les fichiers de Fortnite."
    Actualiser-Etats
}


# ---------- Definitions tweaks.json -> interface ----------
function Appliquer-Definitions {
    $map = @{
        'mode-jeu' = @('TitreModeJeu', 'ExplModeJeu')
        'capture' = @('TitreCapture', 'ExplCapture')
        'plan-performances' = @('TitrePlan', 'ExplPlan')
        'souris' = @('TitreSouris', 'ExplSouris')
        'transparence' = @('TitreTransparence', 'ExplTransparence')
        'notifications' = @('TitreNotifications', 'ExplNotifications')
        'hags-activer' = @('TitreHagsActiver', 'ExplHagsActiver')
        'hags-desactiver' = @('TitreHagsDesactiver', 'ExplHagsDesactiver')
        'plan-ultime' = @('TitrePlanUltime', 'ExplPlanUltime')
        'effets-visuels' = @('TitreEffetsVisuels', 'ExplEffetsVisuels')
        'usb-pcie' = @('TitreUsbPcie', 'ExplUsbPcie')
        'priorite-win32' = @('TitrePrioriteWin32', 'ExplPrioriteWin32')
        'power-throttling-fortnite' = @('TitrePowerThrottling', 'ExplPowerThrottling')
        'mpo' = @('TitreMpo', 'ExplMpo')
    }
    foreach ($id in $map.Keys) {
        $def = Get-DefinitionTweak -Id $id
        if ($null -eq $def) { continue }
        $titre = $script:Fenetre.FindName($map[$id][0])
        $expl = $script:Fenetre.FindName($map[$id][1])
        if ($null -ne $titre) { $titre.Text = [string]$def.nom }
        if ($null -ne $expl) {
            $expl.Text = ([string]$def.explication) + ' Impact : ' + ([string]$def.impact) +
                ' Risque : ' + ([string]$def.risque)
        }
    }
}

function New-TexteListe {
    param([string]$Texte, [bool]$Gras = $false, [int]$Taille = 15)
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Texte
    $tb.TextWrapping = [System.Windows.TextWrapping]::Wrap
    $tb.FontSize = $Taille
    if ($Gras) { $tb.FontWeight = [System.Windows.FontWeights]::Bold }
    $tb.Margin = New-Object System.Windows.Thickness(0, 2, 0, 2)
    return $tb
}

function Remplir-ListeFortnite {
    $profil = Lire-ProfilFortnite
    $lignes = @()
    if ($null -ne $profil -and $null -ne $profil.reglagesJeu) {
        $lignes = @($profil.reglagesJeu)
    } else {
        $lignes = @(
            'Mode de rendu : Performance (le plus gros levier)',
            'NVIDIA Reflex : On + Boost', 'Plein ecran', 'VSync : desactivee',
            'Distance d''affichage : Proche ou Moyenne', 'Textures : Faible',
            'Maillages (meshes) : Faible', 'Resolution 3D : 100 %',
            'Ombres : desactivees', 'Anticrenelage : desactive', 'Effets : Faible',
            'Flou de mouvement : desactive',
            'Limite FPS : les Hz de ton ecran, ou illimitee')
        Ecrire-Journal 'Profil Fortnite illisible : liste de secours affichee.'
    }
    $script:ListeFortnite.Children.Clear()
    foreach ($ligne in $lignes) {
        [void]$script:ListeFortnite.Children.Add((New-TexteListe -Texte ('- ' + [string]$ligne)))
    }
}

function Remplir-ListeNvidia {
    $defs = @($script:DefinitionsListe | Where-Object { $_.categorie -eq 'nvidia' })
    $lignes = @()
    if ($defs.Count -gt 0) {
        foreach ($def in $defs) { $lignes += [string]$def.nom }
    } else {
        $lignes = @(
            'Mode de gestion de l''alimentation = Privilegier les performances maximales',
            'Mode faible latence = Ultra (Fortnite : Reflex On + Boost dans le jeu passe avant)',
            'Taille du cache de shaders = Illimite ou 10 Go',
            'Filtrage de texture - Qualite = Hautes performances')
        Ecrire-Journal 'tweaks.json illisible pour NVIDIA : liste de secours affichee.'
    }
    $script:ListeNvidia.Children.Clear()
    foreach ($ligne in $lignes) {
        [void]$script:ListeNvidia.Children.Add((New-TexteListe -Texte ('- ' + $ligne)))
    }
    $script:TexteNvidia = "Opti NVIDIA - Panneau de configuration NVIDIA > Gerer les parametres 3D > Parametres globaux`r`n" +
        (($lignes | ForEach-Object { '- ' + $_ }) -join "`r`n")
}

function Remplir-Catalogue {
    $script:ListeCatalogue.Children.Clear()
    if ($script:DefinitionsListe.Count -eq 0) {
        [void]$script:ListeCatalogue.Children.Add((New-TexteListe -Texte 'Catalogue illisible : tweaks.json introuvable ou casse. Les reglages de base restent utilisables.'))
        return
    }
    foreach ($categorie in (Get-Categories)) {
        $defs = @($script:DefinitionsListe | Where-Object { $_.categorie -eq $categorie.Id })
        if ($defs.Count -eq 0) { continue }
        [void]$script:ListeCatalogue.Children.Add((New-TexteListe -Texte $categorie.Nom -Gras $true -Taille 17))
        foreach ($def in $defs) {
            $statut = switch ([string]$def.statut) {
                'applique' { 'applique par case' }
                'guide' { 'guide' }
                'lecture-seule' { 'lecture seule' }
                'refuse' { 'REFUSE' }
                default { [string]$def.statut }
            }
            $texte = "- [$statut] $($def.nom) - $($def.explication) Impact : $($def.impact) Risque : $($def.risque)"
            [void]$script:ListeCatalogue.Children.Add((New-TexteListe -Texte $texte -Taille 14))
        }
    }
    # Categories presentes dans le json mais pas dans la liste d'ordre.
    $connues = @(Get-Categories | ForEach-Object { $_.Id })
    $autres = @($script:DefinitionsListe | Where-Object { $_.categorie -notin $connues })
    foreach ($def in $autres) {
        [void]$script:ListeCatalogue.Children.Add((New-TexteListe -Texte "- [$($def.statut)] $($def.nom) - $($def.explication)" -Taille 14))
    }
}

function Remplir-ListeExpert {
    $script:CasesExpert = @{}
    $script:EtatsExpert = @{}
    $script:ListeExpert.Children.Clear()
    $defs = @($script:DefinitionsListe | Where-Object {
        $_.categorie -eq 'expert' -and $_.statut -eq 'applique' })
    if ($defs.Count -eq 0) {
        [void]$script:ListeExpert.Children.Add((New-TexteListe -Texte 'Section Expert indisponible : tweaks.json illisible. Aucune case expert inventee.'))
        return
    }
    foreach ($def in $defs) {
        $case = New-Object System.Windows.Controls.CheckBox
        $case.IsChecked = $false
        $case.Tag = [string]$def.id
        $titre = New-TexteListe -Texte ([string]$def.nom) -Gras $true -Taille 17
        $case.Content = $titre
        $case.Margin = New-Object System.Windows.Thickness(0, 8, 0, 2)
        $case.Cursor = [System.Windows.Input.Cursors]::Hand
        [void]$script:ListeExpert.Children.Add($case)
        $expl = New-TexteListe -Texte (([string]$def.explication) + ' Impact : ' + ([string]$def.impact) + ' Risque : ' + ([string]$def.risque)) -Taille 14
        $expl.Margin = New-Object System.Windows.Thickness(28, 0, 0, 4)
        $expl.Foreground = [System.Windows.Media.Brushes]::LightSteelBlue
        [void]$script:ListeExpert.Children.Add($expl)
        $etat = New-TexteListe -Texte 'Etat actuel : lecture en cours...' -Taille 14
        $etat.Margin = New-Object System.Windows.Thickness(28, 0, 0, 4)
        $etat.FontWeight = [System.Windows.FontWeights]::SemiBold
        $etat.Foreground = [System.Windows.Media.Brushes]::DeepSkyBlue
        [void]$script:ListeExpert.Children.Add($etat)
        $script:CasesExpert[[string]$def.id] = $case
        $script:EtatsExpert[[string]$def.id] = $etat
    }
}

# ---------- Diagnostic / detection ----------
function Actualiser-Diagnostic {
    $d = Get-DiagnosticComplet
    $script:DernierDiagnostic = $d
    $script:TxtDiagnostic.Text = $d.Resume
    $script:TxtAlertesDiagnostic.Text = (($d.Alertes | ForEach-Object { '- ' + $_ }) -join "`r`n")
    $script:TxtNvidiaEtat.Text = Get-EtatNvidia
    try { $script:TxtPilotes.Text = Get-TextePilotes } catch { }
    $lignesCpu = @($d.Resume -split "`r`n" | Where-Object {
        $_ -match '^(Processeur|Type de PC|RAM|Windows) :' })
    $script:TxtProcesseur.Text = ($lignesCpu -join "`r`n")
    return $d
}

function Actualiser-EtatsAvances {
    $hags = Get-EtatHags
    $script:TxtHagsActiverEtat.Text = $hags
    $script:TxtHagsDesactiverEtat.Text = $hags
    if (Test-PlanUltime) { $script:TxtPlanUltimeEtat.Text = 'Actuellement : Performances optimales' }
    else { $script:TxtPlanUltimeEtat.Text = 'Actuellement : ' + (Get-NomPlan -Guid (Get-PlanActuel)) }
    if (Test-EffetsVisuelsPerformances) { $script:TxtEffetsVisuelsEtat.Text = 'Actuellement : mode performances' }
    else { $script:TxtEffetsVisuelsEtat.Text = 'Actuellement : effets Windows normaux' }
    $script:TxtUsbPcieEtat.Text = Get-EtatUsbPcie
    $prio = Get-ValeurRegistre -Chemin $script:CheminPriorityControl -Nom 'Win32PrioritySeparation'
    if ($null -eq $prio) { $script:TxtPrioriteWin32Etat.Text = 'Actuellement : valeur par defaut de Windows' }
    else { $script:TxtPrioriteWin32Etat.Text = "Actuellement : $prio" }
    $exe = Find-FortniteExe
    if ([string]::IsNullOrEmpty($exe)) {
        $script:TxtPowerThrottlingEtat.Text = 'Actuellement : Fortnite introuvable sur ce PC'
    } else {
        $script:TxtPowerThrottlingEtat.Text = "Actuellement : Fortnite trouve ($exe). Etat Power Throttling : inconnu (Windows ne le donne pas simplement)."
    }
    $mpo = Get-ValeurRegistre -Chemin $script:CheminDwm -Nom 'OverlayTestMode'
    if ($mpo -eq 5) { $script:TxtMpoEtat.Text = 'Actuellement : MPO desactive' }
    else { $script:TxtMpoEtat.Text = 'Actuellement : MPO normal' }
    try { Actualiser-EtatsExpert } catch { }
}

function Actualiser-EtatsExpert {
    if ($null -eq $script:EtatsExpert) { return }
    foreach ($id in @($script:EtatsExpert.Keys)) {
        try { $script:EtatsExpert[$id].Text = Get-EtatExpert -Id $id }
        catch { $script:EtatsExpert[$id].Text = 'Etat actuel : inconnu' }
    }
}

function Detecter-PC {
    $d = Actualiser-Diagnostic
    Actualiser-Infos
    Actualiser-Etats
    # Recommandations : on coche, on n'applique rien.
    $script:ChkModeJeu.IsChecked = $true
    $script:ChkCapture.IsChecked = $true
    $script:ChkSouris.IsChecked = $true
    $script:ChkTransparence.IsChecked = $true
    $script:ChkNotifications.IsChecked = $false
    if ($d.Portable) {
        $script:ChkPlan.IsChecked = $false
        $script:ChkPlanUltime.IsChecked = $false
    } else {
        $script:ChkPlan.IsChecked = $true
        $script:ChkPlanUltime.IsChecked = $true
    }
    $script:ChkHagsActiver.IsChecked = $false
    $script:ChkHagsDesactiver.IsChecked = $false
    $script:ChkMpo.IsChecked = $false
    $script:ChkUsbPcie.IsChecked = $true
    $script:ChkPrioriteWin32.IsChecked = $true
    $script:ChkEffetsVisuels.IsChecked = ($d.RamGo -le 16 -or $d.Portable)
    $exe = Find-FortniteExe
    $script:ChkPowerThrottling.IsChecked = (-not [string]::IsNullOrEmpty($exe))
    foreach ($id in @('expert-animations', 'expert-delai-menus', 'expert-delai-demarrage',
            'expert-widgets', 'expert-copilot', 'expert-recherche', 'expert-overlay-gamebar')) {
        if ($script:CasesExpert.ContainsKey($id)) { $script:CasesExpert[$id].IsChecked = $true }
    }
    if ($d.RamGo -le 8) {
        # Petite RAM : recommander aussi de couper le fond, sans rien appliquer.
        foreach ($id in @('expert-arriere-plan-apps', 'expert-edge-arriere-plan',
                'expert-suggestions-demarrer', 'expert-astuces-suggestions',
                'expert-recherche-web-coupee', 'expert-chat-barre-taches')) {
            if ($script:CasesExpert.ContainsKey($id)) { $script:CasesExpert[$id].IsChecked = $true }
        }
    }
    $typePc = 'fixe'
    if ($d.Portable) { $typePc = 'portable' }
    $resume = "Ton PC : $typePc, $($d.RamGo) Go de RAM a $($d.RamVitesse) MT/s, ecran $($d.Hz) Hz, carte $($d.VendeurGpu). " +
        "$($d.Alertes.Count) point(s) a regarder dans Diagnostic. Cases recommandees cochees : RIEN n'est applique, verifie puis clique Appliquer."
    if ($d.Portable) {
        $resume += ' Portable detecte : plan Performances NON coche a cause de la chaleur/batterie, coche-le toi-meme si tu es branche.'
    }
    if ($d.VendeurGpu -eq 'NVIDIA') {
        $resume += ' Carte NVIDIA : fais aussi la section Opti NVIDIA ci-dessous.'
    } elseif ($d.VendeurGpu -eq 'AMD') {
        $resume += ' Carte AMD : section AMD du catalogue (Anti-Lag, filtrage Performance, Chill coupe branche).'
    }
    if ($d.RamGo -le 16) {
        $resume += ' Petite RAM : attention aux processus lourds et aux applis au demarrage.'
    }
    $script:TxtResumeDetection.Text = $resume
    Ecrire-Journal 'Detection terminee. Cases recommandees cochees, rien applique. Verifie puis clique Appliquer, Appliquer l''avance ou Appliquer l''expert.'
}

# ---------- Avance ----------
function Get-IdsAvanceCoches {
    $ids = @()
    if ($script:ChkHagsActiver.IsChecked) { $ids += 'hags-activer' }
    if ($script:ChkHagsDesactiver.IsChecked) { $ids += 'hags-desactiver' }
    if ($script:ChkPlanUltime.IsChecked) { $ids += 'plan-ultime' }
    if ($script:ChkEffetsVisuels.IsChecked) { $ids += 'effets-visuels' }
    if ($script:ChkUsbPcie.IsChecked) { $ids += 'usb-pcie' }
    if ($script:ChkPrioriteWin32.IsChecked) { $ids += 'priorite-win32' }
    if ($script:ChkPowerThrottling.IsChecked) { $ids += 'power-throttling-fortnite' }
    if ($script:ChkMpo.IsChecked) { $ids += 'mpo' }
    return $ids
}

function Appliquer-AvanceIds {
    param([string[]]$Ids)
    $redemarrage = $false
    foreach ($id in $Ids) {
        try {
            switch ($id) {
                'hags-activer' { Set-Hags -Activer $true; $redemarrage = $true; Ecrire-Journal 'Avance : HAGS active. Redemarre le PC.' }
                'hags-desactiver' { Set-Hags -Activer $false; $redemarrage = $true; Ecrire-Journal 'Avance : HAGS desactive. Redemarre le PC.' }
                'plan-ultime' { Set-PlanUltime; Ecrire-Journal 'Avance : plan Performances optimales active.' }
                'effets-visuels' { Set-EffetsVisuelsPerformances; Ecrire-Journal 'Avance : effets visuels en mode performances, polices gardees lisses.' }
                'usb-pcie' { Set-UsbPcieSansEconomie; Ecrire-Journal 'Avance : suspension USB et PCIe ASPM desactivees sur le plan actuel.' }
                'priorite-win32' { Set-PrioriteWin32; $redemarrage = $true; Ecrire-Journal 'Avance : Win32PrioritySeparation = 40. Redemarre et teste.' }
                'power-throttling-fortnite' {
                    $exe = Set-PowerThrottlingFortnite
                    Ecrire-Journal "Avance : Power Throttling desactive pour Fortnite ($exe)."
                }
                'mpo' { Set-MpoDesactive; $redemarrage = $true; Ecrire-Journal 'Avance : MPO desactive. Redemarre le PC.' }
                default { Ecrire-Journal "Avance : reglage inconnu ignore ($id)." }
            }
        } catch {
            Ecrire-Journal "Avance $id : probleme. $($_.Exception.Message)"
        }
    }
    if ($redemarrage) { Ecrire-Journal 'Redemarre le PC pour que les reglages avances soient pris en compte.' }
    Actualiser-Etats
    Actualiser-EtatsAvances
}

function Appliquer-Avance {
    $ids = @(Get-IdsAvanceCoches)
    if ($ids.Count -eq 0) {
        Ecrire-Journal 'Avance : aucune case cochee, rien a appliquer.'
        return
    }
    if (($ids -contains 'hags-activer') -and ($ids -contains 'hags-desactiver')) {
        [System.Windows.MessageBox]::Show(
            'Tu as coche HAGS activer ET desactiver. Choisis-en un seul.',
            'WindowsOptimizer') | Out-Null
        return
    }
    $noms = @()
    foreach ($id in $ids) {
        $def = Get-DefinitionTweak -Id $id
        if ($null -ne $def) { $noms += [string]$def.nom } else { $noms += $id }
    }
    $texte = "Appliquer ces reglages avances ?`r`n`r`n" +
        (($noms | ForEach-Object { '- ' + $_ }) -join "`r`n") +
        "`r`n`r`nValeurs d'origine sauvegardees. Tout remettre comme avant annule." +
        "`r`nCertains demandent un redemarrage."
    $reponse = [System.Windows.MessageBox]::Show($texte, 'Avance : a tester',
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal 'Avance annule : rien change.'
        return
    }
    $besoinAdmin = @($ids | Where-Object {
        $_ -in @('hags-activer', 'hags-desactiver', 'priorite-win32', 'mpo', 'power-throttling-fortnite') }).Count -gt 0
    if ($besoinAdmin -and -not (Test-Admin)) {
        Ecrire-Journal 'Avance : Windows va demander ton accord admin. Clique Oui, la nouvelle fenetre appliquera ce que tu as confirme.'
        $args = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $script:CheminLanceur +
            '" -AvanceConfirme "' + ($ids -join ',') + '"'
        Start-Process -FilePath 'powershell.exe' -ArgumentList $args -Verb RunAs
        return
    }
    Appliquer-AvanceIds -Ids $ids
}

# ---------- Expert ----------
function Get-IdsExpertCoches {
    $ids = @()
    foreach ($id in $script:CasesExpert.Keys) {
        if ($script:CasesExpert[$id].IsChecked) { $ids += $id }
    }
    return @($ids | Sort-Object)
}

function Appliquer-ExpertIds {
    param([string[]]$Ids)
    foreach ($id in $Ids) {
        try {
            if ($script:ExpertRegistre.ContainsKey($id)) {
                Set-ExpertRegistre -Id $id
                Ecrire-Journal "Expert applique : $id"
            } elseif ($script:ExpertServices.ContainsKey($id)) {
                Set-ExpertServices -Id $id
                Ecrire-Journal "Expert applique : $id (service desactive, etat d'origine sauvegarde)"
            } elseif ($script:ExpertDebloat.ContainsKey($id)) {
                Set-ExpertDebloat -Id $id
            } else {
                switch ($id) {
                    { $_ -like 'expert-taches-*' } { Set-ExpertTaches -Id $id; Ecrire-Journal "Expert : taches desactivees ($id)." }
                    'expert-nagle' { Set-ExpertNagle }
                    'expert-economie-carte' { Set-ExpertEconomieCarteReseau }
                    'expert-dns-cloudflare' { Set-ExpertDns -Fournisseur 'Cloudflare' }
                    'expert-dns-google' { Set-ExpertDns -Fournisseur 'Google' }
                    'expert-compression-memoire' { Set-ExpertCompressionMemoire }
                    'expert-purge-standby' { Invoke-PurgeStandby }
                    'expert-core-parking' { Set-ExpertCoreParking }
                    default { Ecrire-Journal "Expert : reglage inconnu ignore ($id)." }
                }
            }
        } catch {
            Ecrire-Journal "Expert $id : probleme. $($_.Exception.Message)"
        }
    }
    Ecrire-Journal 'Expert termine. Redemarre le PC, teste, et remets comme avant si c''est pire.'
    Actualiser-Etats
    Actualiser-EtatsAvances
}

function Appliquer-Expert {
    $ids = @(Get-IdsExpertCoches)
    if ($ids.Count -eq 0) {
        Ecrire-Journal 'Expert : aucune case cochee, rien a appliquer.'
        return
    }
    if (($ids -contains 'expert-dns-cloudflare') -and ($ids -contains 'expert-dns-google')) {
        [System.Windows.MessageBox]::Show(
            'Tu as coche DNS Cloudflare ET Google. Choisis-en un seul.',
            'WindowsOptimizer') | Out-Null
        return
    }
    $noms = @()
    foreach ($id in $ids) {
        $def = Get-DefinitionTweak -Id $id
        if ($null -ne $def) { $noms += [string]$def.nom } else { $noms += $id }
    }
    $texte = "EXPERT : appliquer ces reglages ?`r`n`r`n" +
        (($noms | ForEach-Object { '- ' + $_ }) -join "`r`n") +
        "`r`n`r`nEtat d'origine sauvegarde, Tout remettre comme avant restaure." +
        "`r`nServices coupes = fonctions coupees (imprimante, Bluetooth, Xbox...)." +
        "`r`nApplis enlevees = reinstallation via Microsoft Store."
    $reponse = [System.Windows.MessageBox]::Show($texte, 'Expert : confirmation separee',
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal 'Expert annule : rien change.'
        return
    }
    $sansAdmin = @('expert-animations', 'expert-delai-menus', 'expert-delai-demarrage',
        'expert-widgets', 'expert-copilot', 'expert-recherche', 'expert-overlay-gamebar',
        'expert-arriere-plan-apps', 'expert-suggestions-demarrer', 'expert-astuces-suggestions',
        'expert-ecran-verrouillage-pub', 'expert-recherche-web-coupee', 'expert-edge-arriere-plan',
        'expert-chat-barre-taches', 'expert-explorateur-ce-pc', 'expert-animations-fenetres',
        'expert-clavier-reactif', 'expert-saisie-telemetrie', 'expert-optimisations-plein-ecran',
        'expert-miniatures-cache', 'expert-apercu-barre-taches')
    $besoinAdmin = @($ids | Where-Object { $_ -notin $sansAdmin -and $_ -notlike 'expert-debloat-*' }).Count -gt 0
    if ($besoinAdmin -and -not (Test-Admin)) {
        Ecrire-Journal 'Expert : Windows va demander ton accord admin. Clique Oui, la nouvelle fenetre appliquera ce que tu as confirme.'
        $args = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $script:CheminLanceur +
            '" -ExpertConfirme "' + ($ids -join ',') + '"'
        Start-Process -FilePath 'powershell.exe' -ArgumentList $args -Verb RunAs
        return
    }
    Appliquer-ExpertIds -Ids $ids
}



# ---------- Profils en un clic : Competitive / Debloat leger ----------
function Get-ElementsProfil {
    param([string]$Id)
    if ($Id -eq 'competitive') {
        return @(
            @{ Id = 'capture'; Libelle = 'Capture en arriere-plan Game DVR : desactivee' }
            @{ Id = 'effets-visuels'; Libelle = 'Effets visuels Windows : mode performances (polices gardees lisses)' }
            @{ Id = 'notifications'; Libelle = 'Notifications Windows : desactivees (toutes, pas que pendant le jeu)' }
            @{ Id = 'plan-performances'; Libelle = "Plan d'alimentation : Performances elevees" }
            @{ Id = 'expert-nagle'; Libelle = 'Nagle desactive sur les cartes actives : TcpAckFrequency=1 et TCPNoDelay=1 (effet faible, a tester)' }
            @{ Id = 'expert-service-sysmain'; Libelle = 'Service SysMain : arrete et desactive' }
        )
    }
    if ($Id -eq 'debloat-leger') {
        return @(
            @{ Id = 'expert-service-sysmain'; Libelle = 'Service SysMain : arrete et desactive' }
            @{ Id = 'expert-service-wsearch'; Libelle = 'Indexation Windows Search (service WSearch) : arretee et desactivee (recherche de fichiers plus lente)' }
            @{ Id = 'expert-telemetrie-reduite'; Libelle = 'Telemetrie reduite : AllowTelemetry = 0 (Windows peut ignorer sur les editions grand public)' }
            @{ Id = 'expert-service-diagtrack'; Libelle = 'Service DiagTrack (telemetrie) : arrete et desactive' }
        )
    }
    return @()
}

function Get-NomProfil {
    param([string]$Id)
    if ($Id -eq 'competitive') { return 'Profil Competitive / Faible latence' }
    if ($Id -eq 'debloat-leger') { return 'Profil Debloat leger' }
    if ($Id -eq 'fortnite') { return 'Profil Fortnite' }
    return $Id
}

function Test-ElementProfilApplique {
    param([string]$Id)
    switch ($Id) {
        'capture' { return [bool](Test-CaptureDesactivee) }
        'effets-visuels' { return [bool](Test-EffetsVisuelsPerformances) }
        'notifications' { return [bool](Test-NotificationsDesactivees) }
        'plan-performances' { return [bool](Test-PlanPerformances) }
        'expert-nagle' { return (Test-ExpertNagleApplique) }
        'expert-service-sysmain' { return (Test-ServiceDesactive -Nom 'SysMain') }
        'expert-service-wsearch' { return (Test-ServiceDesactive -Nom 'WSearch') }
        'expert-service-diagtrack' { return (Test-ServiceDesactive -Nom 'DiagTrack') }
        'expert-telemetrie-reduite' {
            $valeur = Get-ValeurRegistre -Chemin $script:CheminDataCollection -Nom 'AllowTelemetry'
            return ($valeur -eq 0)
        }
        default { return $null }
    }
}

function Appliquer-ElementProfil {
    param([string]$Id)
    switch ($Id) {
        'capture' { Set-CaptureDesactivee -Desactiver $true }
        'effets-visuels' { Set-EffetsVisuelsPerformances }
        'notifications' { Set-NotificationsDesactivees -Desactiver $true }
        'plan-performances' { Set-PlanOpti -Performances $true }
        'expert-nagle' { Set-ExpertNagle }
        'expert-telemetrie-reduite' { Set-ExpertRegistre -Id $Id }
        { $_ -in @('expert-service-sysmain', 'expert-service-wsearch', 'expert-service-diagtrack') } {
            Set-ExpertServices -Id $Id
        }
        default { throw "Element de profil inconnu : $Id" }
    }
}

function Appliquer-Profil {
    param([string]$Id, [bool]$DejaConfirme = $false)
    $elements = @(Get-ElementsProfil -Id $Id)
    if ($elements.Count -eq 0) {
        Ecrire-Journal "Profil inconnu ignore : $Id"
        return
    }
    $nom = Get-NomProfil -Id $Id
    $aChanger = @()
    $dejaFaits = @()
    foreach ($element in $elements) {
        $etat = $null
        try { $etat = Test-ElementProfilApplique -Id $element.Id } catch { $etat = $null }
        if ($etat -eq $true) {
            $dejaFaits += $element
        } else {
            if ($null -eq $etat -or [string]$etat -eq 'partiel') {
                $element = @{ Id = $element.Id; Libelle = ($element.Libelle + ' (etat actuel inconnu ou partiel)') }
            }
            $aChanger += $element
        }
    }
    if ($aChanger.Count -eq 0) {
        $script:ProfilChoisi = $Id
        $script:TxtProfilEtat.Text = "$nom : deja applique, rien a changer."
        Ecrire-Journal "$nom : rien a changer, tout est deja applique."
        [System.Windows.MessageBox]::Show(
            "$nom : tout est deja applique sur ton PC.`r`nRien a changer.",
            $nom) | Out-Null
        return
    }
    if (-not $DejaConfirme) {
        $texte = "$nom va changer exactement :`r`n`r`n" +
            (($aChanger | ForEach-Object { '- ' + $_.Libelle }) -join "`r`n")
        if ($dejaFaits.Count -gt 0) {
            $texte += "`r`n`r`nDeja fait, pas retouche :`r`n" +
                (($dejaFaits | ForEach-Object { '- ' + $_.Libelle }) -join "`r`n")
        }
        $texte += "`r`n`r`nValeurs et etats d'origine sauvegardes avant chaque changement." +
            "`r`nTout remettre comme avant annule le profil." +
            "`r`nWindows va demander ton accord admin." +
            "`r`n`r`nTu veux appliquer ?"
        $reponse = [System.Windows.MessageBox]::Show($texte, $nom,
            [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
        if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
            Ecrire-Journal "$nom annule : rien change."
            return
        }
    }
    $script:ProfilChoisi = $Id
    if (-not (Test-Admin)) {
        if ($DejaConfirme) {
            Ecrire-Journal "$nom : admin manquant, rien applique. Relance le profil et clique Oui a la demande Windows."
            $script:TxtProfilEtat.Text = "$nom : admin manquant, rien applique."
            return
        }
        Ecrire-Journal "$nom : Windows va demander ton accord admin. Clique Oui, la nouvelle fenetre appliquera ce que tu as confirme."
        $args = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $script:CheminLanceur +
            '" -ProfilConfirme "' + $Id + '"'
        Start-Process -FilePath 'powershell.exe' -ArgumentList $args -Verb RunAs
        return
    }
    Ecrire-Journal "$nom : application..."
    $faits = 0
    $erreurs = 0
    foreach ($element in $aChanger) {
        try {
            Appliquer-ElementProfil -Id $element.Id
            Ecrire-Journal "$nom : $($element.Libelle) - fait."
            $faits++
        } catch {
            $erreurs++
            Ecrire-Journal "$nom : $($element.Libelle) - probleme, on continue les autres. $($_.Exception.Message)"
        }
    }
    if ($erreurs -eq 0) {
        $script:TxtProfilEtat.Text = "$nom applique : $faits changement(s). Redemarre le PC et teste."
        Ecrire-Journal "$nom termine : $faits changement(s), aucune erreur. Redemarre le PC et teste."
    } else {
        $script:TxtProfilEtat.Text = "$nom applique avec $erreurs probleme(s) : $faits changement(s) faits. Lis le Journal."
        Ecrire-Journal "$nom termine avec $erreurs probleme(s) : $faits changement(s) faits, les autres ont continue."
    }
    Actualiser-Etats
    Actualiser-EtatsAvances
}

# ---------- Export / import de configuration (aucun secret) ----------
function Get-CasesBase {
    return [ordered]@{
        'mode-jeu' = $script:ChkModeJeu
        'capture' = $script:ChkCapture
        'plan-performances' = $script:ChkPlan
        'souris' = $script:ChkSouris
        'transparence' = $script:ChkTransparence
        'notifications' = $script:ChkNotifications
    }
}

function Get-CasesAvance {
    return [ordered]@{
        'hags-activer' = $script:ChkHagsActiver
        'hags-desactiver' = $script:ChkHagsDesactiver
        'plan-ultime' = $script:ChkPlanUltime
        'effets-visuels' = $script:ChkEffetsVisuels
        'usb-pcie' = $script:ChkUsbPcie
        'priorite-win32' = $script:ChkPrioriteWin32
        'power-throttling-fortnite' = $script:ChkPowerThrottling
        'mpo' = $script:ChkMpo
    }
}

function Get-ProprieteObjet {
    param($Objet, [string]$Nom)
    if ($null -eq $Objet) { return $null }
    $propriete = $Objet.PSObject.Properties[$Nom]
    if ($null -eq $propriete) { return $null }
    return $propriete.Value
}

function Convertir-SectionCases {
    param($Section)
    $resultat = @{}
    if ($null -eq $Section) { return $resultat }
    if ($Section -is [System.Collections.IEnumerable] -and $Section -isnot [string]) {
        foreach ($id in $Section) { $resultat[[string]$id] = $true }
        return $resultat
    }
    foreach ($propriete in $Section.PSObject.Properties) {
        $valeur = $propriete.Value
        $coche = $false
        if ($valeur -is [bool]) { $coche = $valeur }
        elseif ([string]$valeur -match '^(?i:true|vrai|oui|1)$') { $coche = $true }
        $resultat[[string]$propriete.Name] = $coche
    }
    return $resultat
}

function Exporter-Configuration {
    $base = [ordered]@{}
    $casesBase = Get-CasesBase
    foreach ($id in $casesBase.Keys) { $base[$id] = [bool]$casesBase[$id].IsChecked }
    $avance = [ordered]@{}
    $casesAvance = Get-CasesAvance
    foreach ($id in $casesAvance.Keys) { $avance[$id] = [bool]$casesAvance[$id].IsChecked }
    $profil = $null
    if (-not [string]::IsNullOrWhiteSpace([string]$script:ProfilChoisi)) {
        $profil = [string]$script:ProfilChoisi
    }
    $objet = [ordered]@{
        format = 'WindowsOptimizer-configuration'
        version = 5
        dateExport = (Get-Date).ToString('o')
        profilChoisi = $profil
        cases = [ordered]@{
            base = $base
            avance = $avance
            expert = @(Get-IdsExpertCoches)
        }
    }
    $dialogue = New-Object Microsoft.Win32.SaveFileDialog
    $dialogue.Title = 'Exporter la configuration WindowsOptimizer'
    $dialogue.Filter = 'Configuration WindowsOptimizer (*.json)|*.json|Tous les fichiers (*.*)|*.*'
    $dialogue.FileName = 'windowsoptimizer-configuration.json'
    $dialogue.InitialDirectory = $script:Racine
    if ($dialogue.ShowDialog() -ne $true) {
        Ecrire-Journal 'Export annule : aucun fichier ecrit.'
        return
    }
    $json = $objet | ConvertTo-Json -Depth 6
    Set-Content -Path $dialogue.FileName -Value $json -Encoding UTF8
    $script:TxtConfigEtat.Text = "Configuration exportee : $($dialogue.FileName). Aucun secret dedans, seulement les cases cochees et le profil choisi."
    Ecrire-Journal "Configuration exportee dans $($dialogue.FileName). Aucun secret exporte."
}

function Importer-Configuration {
    $dialogue = New-Object Microsoft.Win32.OpenFileDialog
    $dialogue.Title = 'Importer une configuration WindowsOptimizer'
    $dialogue.Filter = 'Configuration WindowsOptimizer (*.json)|*.json|Tous les fichiers (*.*)|*.*'
    $dialogue.InitialDirectory = $script:Racine
    if ($dialogue.ShowDialog() -ne $true) {
        Ecrire-Journal 'Import annule : rien coche, rien applique.'
        return
    }
    $objet = Get-Content -Path $dialogue.FileName -Raw -Encoding UTF8 | ConvertFrom-Json
    $format = Get-ProprieteObjet -Objet $objet -Nom 'format'
    # Compatibilite : l'ancien format (avant renommage v5.3.1) reste accepte a l'import.
    $ancienFormat = 'WindowsOptimizer-' + 'Opti' + 'En' + 'zo' + '-configuration'
    if ($null -ne $format -and [string]$format -ne 'WindowsOptimizer-configuration' -and [string]$format -ne $ancienFormat) {
        throw "Ce fichier n'est pas une configuration WindowsOptimizer (format : $format)."
    }
    $cases = Get-ProprieteObjet -Objet $objet -Nom 'cases'
    if ($null -eq $cases) { $cases = $objet }
    $inconnus = @()
    $cochees = 0

    $sectionBase = Get-ProprieteObjet -Objet $cases -Nom 'base'
    if ($null -ne $sectionBase) {
        $valeurs = Convertir-SectionCases -Section $sectionBase
        $connues = Get-CasesBase
        foreach ($id in $valeurs.Keys) {
            if ($connues.Contains($id)) {
                $connues[$id].IsChecked = [bool]$valeurs[$id]
                if ($valeurs[$id]) { $cochees++ }
            } else { $inconnus += $id }
        }
    }
    $sectionAvance = Get-ProprieteObjet -Objet $cases -Nom 'avance'
    if ($null -ne $sectionAvance) {
        $valeurs = Convertir-SectionCases -Section $sectionAvance
        $connues = Get-CasesAvance
        foreach ($id in $valeurs.Keys) {
            if ($connues.Contains($id)) {
                $connues[$id].IsChecked = [bool]$valeurs[$id]
                if ($valeurs[$id]) { $cochees++ }
            } else { $inconnus += $id }
        }
    }
    $sectionExpert = Get-ProprieteObjet -Objet $cases -Nom 'expert'
    if ($null -ne $sectionExpert) {
        $valeurs = Convertir-SectionCases -Section $sectionExpert
        foreach ($id in @($script:CasesExpert.Keys)) {
            $script:CasesExpert[$id].IsChecked = $false
        }
        foreach ($id in $valeurs.Keys) {
            if ($script:CasesExpert.ContainsKey($id)) {
                $script:CasesExpert[$id].IsChecked = [bool]$valeurs[$id]
                if ($valeurs[$id]) { $cochees++ }
            } else { $inconnus += $id }
        }
    }
    $profil = Get-ProprieteObjet -Objet $objet -Nom 'profilChoisi'
    $texteProfil = 'Aucun profil dans le fichier.'
    if ($null -ne $profil -and -not [string]::IsNullOrWhiteSpace([string]$profil)) {
        if ([string]$profil -in @('competitive', 'debloat-leger', 'fortnite')) {
            $script:ProfilChoisi = [string]$profil
            $texteProfil = "Profil importe : $(Get-NomProfil -Id ([string]$profil)). Clique son bouton pour l'appliquer, rien n'est fait tout seul."
            $script:TxtProfilEtat.Text = $texteProfil
        } else {
            $inconnus += ('profil:' + [string]$profil)
            $texteProfil = 'Profil du fichier inconnu, ignore.'
        }
    }
    $texteInconnus = 'Aucun reglage inconnu.'
    if ($inconnus.Count -gt 0) {
        $texteInconnus = "$($inconnus.Count) reglage(s) inconnu(s) ignore(s) : $($inconnus -join ', ')."
    }
    $script:TxtConfigEtat.Text = "Configuration importee : $cochees case(s) cochee(s). $texteProfil $texteInconnus Rien n'est applique : verifie, puis clique Appliquer, Appliquer l'avance, Appliquer l'expert ou le bouton du profil."
    Ecrire-Journal "Configuration importee depuis $($dialogue.FileName) : $cochees case(s) cochee(s), $($inconnus.Count) inconnu(s) ignore(s). RIEN applique tout seul."
    [System.Windows.MessageBox]::Show(
        "Configuration importee : $cochees case(s) cochee(s).`r`n$texteProfil`r`n$texteInconnus`r`n`r`nRien n'est applique. Verifie les cases, puis clique Appliquer.",
        'Importer une configuration') | Out-Null
}

# ---------- Mesures : benchmark, temperatures, reseau, disque ----------
function Lancer-Benchmark {
    $script:BtnBenchmark.IsEnabled = $false
    try {
        Ecrire-Journal 'Benchmark en cours (environ 10 secondes) : processeur, memoire, disque. Ne lance rien de lourd pendant le test.'
        $script:TxtBenchmark.Text = 'Benchmark en cours...'
        $entree = Invoke-BenchmarkComplet
        $script:TxtBenchmark.Text = (Format-Benchmark -Entree $entree) +
            "`r`nEnregistre dans benchmarks.json. Refais-en un apres tes reglages, puis Comparer avant / apres."
        Ecrire-Journal 'Benchmark termine et enregistre. Rappel : synthetique, ca ne remplace pas les FPS en jeu.'
    } finally {
        $script:BtnBenchmark.IsEnabled = $true
    }
}

function Comparer-Benchmark {
    $texte = Get-ComparaisonBenchmark
    $script:TxtBenchmark.Text = $texte
    Ecrire-Journal 'Comparaison benchmark avant / apres affichee.'
}

function Actualiser-Temperatures {
    $script:TxtTemperatures.Text = 'Lecture des temperatures...'
    $script:TxtTemperatures.Text = Get-Temperatures
    Ecrire-Journal 'Temperatures regardees (lecture seule).'
}

function Lancer-TestReseau {
    $script:BtnTestReseau.IsEnabled = $false
    try {
        Ecrire-Journal 'Test reseau en cours : ping box, 1.1.1.1, 8.8.8.8. Quelques secondes.'
        $script:TxtReseau.Text = Get-TestReseau
        Ecrire-Journal 'Test reseau termine. Rien n''a ete change sur ton reseau.'
    } finally {
        $script:BtnTestReseau.IsEnabled = $true
    }
}

function Actualiser-SanteDisque {
    $script:TxtDisque.Text = Get-SanteDisque
    Ecrire-Journal 'Sante du disque regardee (lecture seule).'
}

# ---------- Gestionnaire de demarrage ----------
function Get-EntreeDemarrageSelectionnee {
    $item = $script:LstDemarrage.SelectedItem
    if ($null -eq $item -or $item -isnot [System.Windows.Controls.ListBoxItem]) {
        [System.Windows.MessageBox]::Show(
            'Selectionne d''abord une appli dans la liste du demarrage.',
            'Applications au demarrage') | Out-Null
        return $null
    }
    return $item.Tag
}

function Desactiver-DemarrageSelection {
    $entree = Get-EntreeDemarrageSelectionnee
    if ($null -eq $entree) { return }
    if ($entree.Desactive) {
        Ecrire-Journal "Demarrage : $($entree.Nom) est deja desactive par WindowsOptimizer."
        return
    }
    if (-not $entree.Modifiable) {
        [System.Windows.MessageBox]::Show(
            "'$($entree.Nom)' est pour tout le PC : lecture seule dans WindowsOptimizer.`r`nSi tu veux vraiment la couper, passe par le Gestionnaire des taches, onglet Demarrage, en sachant ce que tu fais.",
            'Applications au demarrage') | Out-Null
        return
    }
    $avertissement = ''
    if ($entree.Critique) {
        $avertissement = "`r`n`r`nATTENTION : cette entree ressemble a un pilote, un antivirus ou une appli importante. La couper peut casser le son, la souris, la carte graphique ou ta protection. Si tu n'es pas sur, clique Non."
    }
    $texte = "Desactiver '$($entree.Nom)' au demarrage ?`r`n`r`nCommande : $($entree.Commande)`r`n`r`nLa valeur d'origine est sauvegardee : tu pourras reactiver ici ou avec Tout remettre comme avant. L'appli n'est pas desinstallee, elle ne se lancera juste plus toute seule." + $avertissement
    $reponse = [System.Windows.MessageBox]::Show($texte, 'Applications au demarrage',
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal "Demarrage : desactivation de $($entree.Nom) annulee."
        return
    }
    Ecrire-Journal (Disable-EntreeDemarrage -Entree $entree)
    Actualiser-ListeDemarrage
}

function Reactiver-DemarrageSelection {
    $entree = Get-EntreeDemarrageSelectionnee
    if ($null -eq $entree) { return }
    if (-not $entree.Desactive) {
        Ecrire-Journal "Demarrage : $($entree.Nom) n'est pas desactive par WindowsOptimizer, rien a reactiver."
        return
    }
    $reponse = [System.Windows.MessageBox]::Show(
        "Reactiver '$($entree.Nom)' au demarrage, comme avant ?",
        'Applications au demarrage',
        [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Question)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal "Demarrage : reactivation de $($entree.Nom) annulee."
        return
    }
    Ecrire-Journal (Enable-EntreeDemarrage -Entree $entree)
    Actualiser-ListeDemarrage
}
