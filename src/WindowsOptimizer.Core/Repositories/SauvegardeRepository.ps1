# Sauvegarde des valeurs d'origine (JSON a la racine).
# ---------- Sauvegarde des valeurs d'origine (fichier JSON local) ----------

function Convertir-EnHashtable {
    param($Objet)
    if ($null -eq $Objet) { return $null }
    if ($Objet -is [hashtable]) { return $Objet }
    if ($Objet -is [System.Collections.IEnumerable] -and $Objet -isnot [string]) {
        $liste = @()
        foreach ($element in $Objet) { $liste += Convertir-EnHashtable -Objet $element }
        return $liste
    }
    if ($Objet -is [System.Management.Automation.PSCustomObject]) {
        $table = @{}
        foreach ($propriete in $Objet.PSObject.Properties) {
            $table[$propriete.Name] = Convertir-EnHashtable -Objet $propriete.Value
        }
        return $table
    }
    return $Objet
}

function Lire-Sauvegarde {
    if (-not (Test-Path -Path $script:FichierSauvegarde)) { return @{} }
    $texte = Get-Content -Path $script:FichierSauvegarde -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($texte)) { return @{} }
    $objet = $texte | ConvertFrom-Json
    $table = Convertir-EnHashtable -Objet $objet
    if ($null -eq $table) { return @{} }
    return $table
}

function Sauvegarder-Original {
    # Sauvegarde une seule fois, avant le premier changement de ce réglage.
    # Si la sauvegarde échoue, on arrête : pas de changement sans retour possible.
    param([string]$Cle, $Valeur)
    $sauvegarde = Lire-Sauvegarde
    if ($sauvegarde.ContainsKey($Cle)) { return }
    $sauvegarde[$Cle] = $Valeur
    $json = $sauvegarde | ConvertTo-Json -Depth 8
    Set-Content -Path $script:FichierSauvegarde -Value $json -Encoding UTF8
}


function Sauvegarder-OriginalFusion {
    # Comme Sauvegarder-Original, mais fusionne des sous-cles :
    # appliquer un deuxieme tweak expert ne perd pas la sauvegarde du premier.
    param([string]$Cle, [hashtable]$SousValeurs)
    $sauvegarde = Lire-Sauvegarde
    if (-not $sauvegarde.ContainsKey($Cle) -or $sauvegarde[$Cle] -isnot [hashtable]) {
        $sauvegarde[$Cle] = @{}
    }
    foreach ($sousCle in $SousValeurs.Keys) {
        if (-not $sauvegarde[$Cle].ContainsKey($sousCle)) {
            $sauvegarde[$Cle][$sousCle] = $SousValeurs[$sousCle]
        }
    }
    $json = $sauvegarde | ConvertTo-Json -Depth 10
    Set-Content -Path $script:FichierSauvegarde -Value $json -Encoding UTF8
}
