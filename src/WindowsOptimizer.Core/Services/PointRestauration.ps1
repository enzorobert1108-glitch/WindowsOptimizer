# Point de restauration Windows.
function New-PointRestauration {
    if (-not (Test-Admin)) {
        Ecrire-Journal "Point de restauration : Windows va demander ton accord (admin). Clique Oui."
        $scriptChemin = $script:CheminLanceur
        $arguments = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + $scriptChemin + '" -PointRestaurationSeul'
        Start-Process -FilePath 'powershell.exe' -ArgumentList $arguments -Verb RunAs
        Ecrire-Journal "Une fenetre va s'ouvrir pour creer le point. Attends son message."
        return
    }
    try {
        Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'WindowsOptimizer avant optimisation' -RestorePointType 'MODIFY_SETTINGS'
        Ecrire-Journal "Point de restauration cree. Tu peux changer les reglages."
        return $true
    } catch {
        Ecrire-Journal "Point de restauration pas cree : $($_.Exception.Message)"
        Ecrire-Journal "Windows limite parfois a un point par jour. Si tu en as deja un recent, c'est bon."
        return $false
    }
}

