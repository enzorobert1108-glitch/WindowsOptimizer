# Plans alimentation via powercfg.
# ---------- Plan d'alimentation ----------

function Get-PlanActuel {
    $sortie = & powercfg /getactivescheme 2>$null
    if ($null -eq $sortie) { return $null }
    $texte = ($sortie -join ' ')
    if ($texte -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        return $Matches[1].ToLower()
    }
    return $null
}

function Get-NomPlan {
    param([string]$Guid)
    if ($Guid -eq $script:GuidPerformances -or $Guid -eq $script:GuidUltime) { return 'Performances élevées' }
    if ($Guid -eq $script:GuidUltime) { return 'Performances optimales' }
    if ($Guid -eq $script:GuidEquilibre) { return 'Équilibré' }
    if ([string]::IsNullOrEmpty($Guid)) { return 'Inconnu' }
    return 'Autre plan (' + $Guid + ')'
}

function Set-Plan {
    param([string]$Guid)
    & powercfg /setactive $Guid 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { return }
    if ($Guid -eq $script:GuidPerformances -or $Guid -eq $script:GuidUltime) {
        # Le plan n'existe pas encore sur ce PC : on le crée, puis on l'active.
        $sortie = & powercfg /duplicatescheme $Guid 2>$null
        $texte = ($sortie -join ' ')
        if ($texte -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
            $nouveauGuid = $Matches[1]
            & powercfg /setactive $nouveauGuid 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { return }
        }
    }
    throw "Windows n'a pas accepté le changement de plan d'alimentation."
}

