# Tout remettre comme avant (base + avance + expert + demarrage).
function Restore-ToutCommeAvant {
    $sauvegarde = Lire-Sauvegarde
    if ($sauvegarde.Count -eq 0) {
        Ecrire-Journal "Rien a remettre : aucun changement fait avec WindowsOptimizer pour le moment."
        return $false
    }
    $reponse = [System.Windows.MessageBox]::Show(
        "Remettre tous les reglages comme avant WindowsOptimizer ?",
        'WindowsOptimizer',
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Question)
    if ($reponse -ne [System.Windows.MessageBoxResult]::Yes) {
        Ecrire-Journal "Remise comme avant annulee."
        return $false
    }
    $erreurs = 0
    foreach ($cle in @($sauvegarde.Keys)) {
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
                'Demarrage' {
                    Restore-Demarrage -Valeur $valeur
                }
                default {
                    Restore-CleAvancee -Cle $cle -Valeur $valeur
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
        Ecrire-Journal "Tout est remis comme avant."
        return $true
    }
    Ecrire-Journal "La sauvegarde est gardee. Tu pourras reessayer."
    return $false
}

