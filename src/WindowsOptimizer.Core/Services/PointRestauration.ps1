# Point de restauration Windows.
function New-PointRestauration {
    if (-not (Test-Admin)) {
        Ecrire-Journal "Point de restauration : Windows va demander ton accord (admin). Clique Oui."
        $scriptChemin = $script:CheminLanceur
        $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $scriptChemin + '" -PointRestaurationSeul'
        Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs
        Ecrire-Journal "Une fenêtre va s'ouvrir pour créer le point. Attends son message."
        return
    }
    try {
        Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'OptiEnzo avant opti' -RestorePointType 'MODIFY_SETTINGS'
        Ecrire-Journal "Point de restauration créé. Tu peux changer les réglages."
        return $true
    } catch {
        Ecrire-Journal "Point de restauration pas créé : $($_.Exception.Message)"
        Ecrire-Journal "Windows limite parfois à un point par jour. Si tu en as déjà un récent, c'est bon."
        return $false
    }
}

