# WindowsOptimizer (WindowsOptimizer v5.3.1) - lanceur PowerShell/WPF, rien a installer.
# Double-clic sur Lancer-WindowsOptimizer.bat a la racine.
param(
    [switch]$PointRestaurationSeul,
    [string]$AvanceConfirme = '',
    [string]$ExpertConfirme = '',
    [string]$ProfilConfirme = ''
)

$ErrorActionPreference = 'Stop'
# Chemins relatifs a l'emplacement du script, pas au dossier de lancement.
$script:DossierWpf = $PSScriptRoot
# Version compilee en .exe (PS2EXE) : $PSScriptRoot est vide, l'exe est a la
# racine du dossier WindowsOptimizer et charge les fichiers de src\ a cote.
# L'exe seul ne suffit donc pas, il lui faut tout le dossier.
if ([string]::IsNullOrEmpty($script:DossierWpf) -or
    -not (Test-Path -Path (Join-Path $script:DossierWpf 'Views\MainWindow.xaml'))) {
    try {
        $dossierExe = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
        $candidat = Join-Path $dossierExe 'src\WindowsOptimizer.WPF'
        if (Test-Path -Path (Join-Path $candidat 'Views\MainWindow.xaml')) {
            $script:DossierWpf = $candidat
        }
    } catch { }
}
if ([string]::IsNullOrEmpty($script:DossierWpf)) {
    $script:DossierWpf = Split-Path -Parent $MyInvocation.MyCommand.Path
}
$script:CheminLanceur = Join-Path $script:DossierWpf 'WindowsOptimizer.ps1'
$script:Racine = Split-Path -Parent (Split-Path -Parent $script:DossierWpf)
$script:Dossier = $script:Racine
$script:FichierSauvegarde = Join-Path $script:Racine 'sauvegarde-originale.json'
$script:FichierBenchmark = Join-Path $script:Racine 'benchmarks.json'
# Compatibilite v2 : recuperer l'ancienne sauvegarde si elle existe a cote.
if (-not (Test-Path -Path $script:FichierSauvegarde)) {
    $ancienne = Join-Path (Split-Path -Parent $script:Racine) (('Opti' + 'En' + 'zo') + '\sauvegarde-originale.json')  # ancien dossier, avant renommage v5.3.1
    if (Test-Path -Path $ancienne) {
        try { Copy-Item -Path $ancienne -Destination $script:FichierSauvegarde } catch { }
    }
}
$script:JournalBox = $null
$script:EtatInitial = @{}
$script:DefinitionsTweaks = @{}
$script:DefinitionsListe = @()
$script:CasesExpert = @{}
$script:EtatsExpert = @{}
$script:ProfilChoisi = ''
$script:TexteNvidia = ''
$script:DernierDiagnostic = $null
$script:GuidPerformances = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$script:GuidEquilibre = '381b4222-f694-41f0-9685-ff5bb260df2e'
$script:GuidUltime = 'e9a42b02-d5df-448d-aa00-03f14749eb61'

$core = Join-Path $script:Racine 'src\WindowsOptimizer.Core'
. (Join-Path $script:DossierWpf 'Services\Journal.ps1')
. (Join-Path $core 'Utils\Registre.ps1')
. (Join-Path $core 'Repositories\SauvegardeRepository.ps1')
. (Join-Path $core 'Utils\PowerCfg.ps1')
. (Join-Path $core 'Utils\Souris.ps1')
. (Join-Path $core 'Services\PointRestauration.ps1')
. (Join-Path $core 'Services\MiseAJour.ps1')
. (Join-Path $core 'Models\Modeles.ps1')
. (Join-Path $core 'Categories\Categories.ps1')
. (Join-Path $core 'Tweaks\ReglagesBase.ps1')
. (Join-Path $core 'Tweaks\ReglagesAvances.ps1')
. (Join-Path $core 'Tweaks\Diagnostic.ps1')
. (Join-Path $core 'Tweaks\Mesures.ps1')
. (Join-Path $core 'Tweaks\Demarrage.ps1')
. (Join-Path $core 'Utils\Restauration.ps1')
. (Join-Path $script:DossierWpf 'Models\TweakDefinitions.ps1')
. (Join-Path $script:DossierWpf 'ViewModels\MainViewModel.ps1')

if ($PointRestaurationSeul) {
    Add-Type -AssemblyName PresentationFramework
    $ok = New-PointRestauration
    if ($ok) {
        [System.Windows.MessageBox]::Show(
            "Point de restauration cree.`r`nTu peux revenir a WindowsOptimizer et appliquer tes reglages.",
            'WindowsOptimizer') | Out-Null
    } else {
        [System.Windows.MessageBox]::Show(
            "Le point de restauration n'a pas ete cree.`r`nWindows limite parfois a un point par jour.`r`nSi tu en as deja un recent, tu peux continuer.",
            'WindowsOptimizer') | Out-Null
    }
    exit
}

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

try {
    $cheminXaml = Join-Path $script:DossierWpf 'Views\MainWindow.xaml'
    $xamlTexte = Get-Content -Path $cheminXaml -Raw -Encoding UTF8
    [xml]$xaml = $xamlTexte
    $lecteur = New-Object System.Xml.XmlNodeReader $xaml
    $script:Fenetre = [System.Windows.Markup.XamlReader]::Load($lecteur)

    $noms = @(
        'TxtInfos','BtnDetecter','TxtResumeDetection','BtnActualiser','BtnPoint',
        'TxtDiagnostic','TxtAlertesDiagnostic','BtnAffichageAvance','BtnSecuriteWindows',
        'BtnActualiserDiagnostic','BtnOptiFortnite','ListeFortnite',
        'ChkModeJeu','TxtModeJeuEtat','ChkCapture','TxtCaptureEtat','ChkPlan','TxtPlanEtat',
        'ChkSouris','TxtSourisEtat','ChkTransparence','TxtTransparenceEtat',
        'ChkNotifications','TxtNotificationsEtat','TxtHagsEtat',
        'BtnAppliquer','BtnToutRemettre',
        'ChkHagsActiver','TxtHagsActiverEtat','ChkHagsDesactiver','TxtHagsDesactiverEtat',
        'ChkPlanUltime','TxtPlanUltimeEtat','ChkEffetsVisuels','TxtEffetsVisuelsEtat',
        'ChkUsbPcie','TxtUsbPcieEtat','ChkPrioriteWin32','TxtPrioriteWin32Etat',
        'ChkPowerThrottling','TxtPowerThrottlingEtat','ChkMpo','TxtMpoEtat',
        'BtnAppliquerAvance','BtnParametresGraphiques',
        'TxtNvidiaEtat','ListeNvidia','BtnPanneauNvidia','BtnCopierNvidia',
        'TxtBenchmark','BtnBenchmark','BtnComparerBenchmark',
        'TxtTemperatures','BtnTemperatures','TxtReseau','BtnTestReseau',
        'TxtPilotes','BtnPiloteNvidia','BtnPiloteAmd','BtnPiloteIntel',
        'TxtDisque','BtnSanteDisque','BtnOptimiserDisque',
        'TxtDemarrageEtat','BtnDesactiverDemarrage','BtnReactiverDemarrage',
        'TxtProcesseur','BtnPiloteChipset','ListeExpert','BtnAppliquerExpert',
        'BtnProfilCompetitive','BtnProfilDebloat','TxtProfilEtat',
        'BtnExporterConfig','BtnImporterConfig','TxtConfigEtat',
        'TxtVersionActuelle','BtnVerifierMaj','TxtMajEtat',
        'LstDemarrage','BtnGestionnaire','TxtTemp','BtnNettoyerTemp',
        'ListeCatalogue','TxtJournal')
    foreach ($nom in $noms) {
        Set-Variable -Name $nom -Scope Script -Value $script:Fenetre.FindName($nom)
    }
    $script:JournalBox = $script:TxtJournal

    # ---------- Navigation par sections (v5.3.1) ----------
    # Une seule section visible a la fois, les autres sont repliees.
    # Tous les controles restent dans la meme fenetre : FindName et les
    # handlers existants continuent de marcher sans changement.
    $script:SectionsNav = @(
        @{ Bouton = 'NavAccueil';   Panneau = 'PanelAccueil' },
        @{ Bouton = 'NavOptimiser'; Panneau = 'PanelOptimiser' },
        @{ Bouton = 'NavFortnite';  Panneau = 'PanelFortnite' },
        @{ Bouton = 'NavBenchmark'; Panneau = 'PanelBenchmark' },
        @{ Bouton = 'NavSauvegarde'; Panneau = 'PanelSauvegarde' },
        @{ Bouton = 'NavAvance';    Panneau = 'PanelAvance' }
    )
    foreach ($section in $script:SectionsNav) {
        Set-Variable -Name $section.Bouton -Scope Script -Value $script:Fenetre.FindName($section.Bouton)
        Set-Variable -Name $section.Panneau -Scope Script -Value $script:Fenetre.FindName($section.Panneau)
    }
    $script:ZoneContenu = $script:Fenetre.FindName('ZoneContenu')
    function Afficher-Section {
        param([string]$NomPanneau)
        foreach ($section in $script:SectionsNav) {
            $panneau = Get-Variable -Name $section.Panneau -Scope Script -ValueOnly
            $bouton = Get-Variable -Name $section.Bouton -Scope Script -ValueOnly
            if ($section.Panneau -eq $NomPanneau) {
                $panneau.Visibility = [System.Windows.Visibility]::Visible
                $bouton.Background = [System.Windows.Media.Brushes]::DarkSlateGray
                $bouton.Foreground = [System.Windows.Media.Brushes]::White
                $bouton.FontWeight = [System.Windows.FontWeights]::Bold
            } else {
                $panneau.Visibility = [System.Windows.Visibility]::Collapsed
                $bouton.Background = [System.Windows.Media.Brushes]::Transparent
                $bouton.Foreground = [System.Windows.Media.Brushes]::LightSteelBlue
                $bouton.FontWeight = [System.Windows.FontWeights]::SemiBold
            }
        }
        if ($script:ZoneContenu) { $script:ZoneContenu.ScrollToTop() }
    }
    foreach ($section in $script:SectionsNav) {
        $nomPanneau = $section.Panneau
        $boutonNav = Get-Variable -Name $section.Bouton -Scope Script -ValueOnly
        $boutonNav.Add_Click({ Afficher-Section -NomPanneau $nomPanneau }.GetNewClosure())
    }
    Afficher-Section -NomPanneau 'PanelAccueil'

    $definitionsOk = Lire-DefinitionsTweaks
    Appliquer-Definitions
    Remplir-ListeFortnite
    Remplir-ListeNvidia
    Remplir-ListeExpert
    Remplir-Catalogue

    . (Join-Path $script:DossierWpf 'Commands\Commandes.ps1')

    Actualiser-Infos
    Actualiser-Etats
    try { [void](Actualiser-Diagnostic) } catch {
        Ecrire-Journal "Diagnostic au demarrage : probleme. $($_.Exception.Message)"
    }
    if ($definitionsOk) {
        Ecrire-Journal "WindowsOptimizer v5.3.1 pret. $($script:DefinitionsListe.Count) reglages charges depuis tweaks.json. Commence par un benchmark, DETECTER MON PC, puis le point de restauration."
    } else {
        Ecrire-Journal 'WindowsOptimizer v5.3.1 pret, mais tweaks.json est illisible : textes de secours affiches, section Expert desactivee.'
    }
    if (Test-Path -Path $script:FichierSauvegarde) {
        Ecrire-Journal "Une sauvegarde d'origine existe deja : Tout remettre comme avant peut l'utiliser."
    }
    if (-not [string]::IsNullOrWhiteSpace($AvanceConfirme)) {
        Ecrire-Journal 'Fenetre admin : application des reglages avances que tu as confirmes.'
        Appliquer-AvanceIds -Ids @($AvanceConfirme -split ',' | Where-Object { $_ })
    }
    if (-not [string]::IsNullOrWhiteSpace($ExpertConfirme)) {
        Ecrire-Journal 'Fenetre admin : application des reglages expert que tu as confirmes.'
        Appliquer-ExpertIds -Ids @($ExpertConfirme -split ',' | Where-Object { $_ })
    }
    if (-not [string]::IsNullOrWhiteSpace($ProfilConfirme)) {
        Ecrire-Journal 'Fenetre admin : application du profil que tu as confirme.'
        Appliquer-Profil -Id $ProfilConfirme -DejaConfirme $true
    }
    try {
        $infosVersion = Get-InfosVersionLocale
        $script:TxtVersionActuelle.Text = "Version actuelle : $($infosVersion.Version) (depot GitHub $($infosVersion.Depot), branche $($infosVersion.Branche))"
    } catch { }
    # Verification discrete 3 secondes apres l'ouverture : journal + texte
    # seulement, aucun popup, aucun telechargement sans confirmation.
    $script:TimerMaj = New-Object System.Windows.Threading.DispatcherTimer
    $script:TimerMaj.Interval = [TimeSpan]::FromSeconds(3)
    $script:TimerMaj.Add_Tick({
        $script:TimerMaj.Stop()
        Verifier-MiseAJourAuLancement
    })
    $script:Fenetre.Add_Loaded({ $script:TimerMaj.Start() })
    [void]$script:Fenetre.ShowDialog()
} catch {
    $message = "WindowsOptimizer a eu un probleme au demarrage.`r`n`r`n" + $_.Exception.Message
    try {
        [System.Windows.MessageBox]::Show($message, 'WindowsOptimizer') | Out-Null
    } catch {
        Write-Host $message
    }
}
