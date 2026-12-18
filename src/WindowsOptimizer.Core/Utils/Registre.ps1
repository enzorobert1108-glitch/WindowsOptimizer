# Registre : lecture, ecriture, photo des valeurs.
# ---------- Registre : lire, ecrire, remettre comme avant ----------

function Get-ValeurRegistre {
    param([string]$Chemin, [string]$Nom)
    if (-not (Test-Path -Path $Chemin)) { return $null }
    $proprietes = Get-ItemProperty -Path $Chemin
    $propriete = $proprietes.PSObject.Properties[$Nom]
    if ($null -eq $propriete) { return $null }
    return $propriete.Value
}

function Set-ValeurRegistre {
    param([string]$Chemin, [string]$Nom, $Valeur, [string]$Type)
    if (-not (Test-Path -Path $Chemin)) {
        New-Item -Path $Chemin -Force | Out-Null
    }
    if ($Type -eq 'Binary' -and $null -ne $Valeur -and $Valeur -isnot [byte[]]) {
        $Valeur = [byte[]]@($Valeur | ForEach-Object { [byte]$_ })
    }
    New-ItemProperty -Path $Chemin -Name $Nom -Value $Valeur -PropertyType $Type -Force | Out-Null
}

function Remove-ValeurRegistre {
    param([string]$Chemin, [string]$Nom)
    if (Test-Path -Path $Chemin) {
        Remove-ItemProperty -Path $Chemin -Name $Nom -ErrorAction SilentlyContinue
    }
}

function Get-PhotoRegistre {
    # Photo d'une valeur avant changement : elle existait ou non, et sa valeur.
    param([string]$Chemin, [string]$Nom)
    $valeur = Get-ValeurRegistre -Chemin $Chemin -Nom $Nom
    if ($null -eq $valeur) {
        return @{ Existe = $false; Valeur = $null }
    }
    return @{ Existe = $true; Valeur = $valeur }
}

function Set-PhotoRegistre {
    param([string]$Chemin, [string]$Nom, $Photo, [string]$Type)
    if ($null -eq $Photo) { return }
    $existe = $false
    $valeur = $null
    if ($Photo -is [hashtable]) {
        $existe = [bool]$Photo['Existe']
        $valeur = $Photo['Valeur']
    } else {
        $existe = [bool]$Photo.Existe
        $valeur = $Photo.Valeur
    }
    if ($existe) {
        Set-ValeurRegistre -Chemin $Chemin -Nom $Nom -Valeur $valeur -Type $Type
    } else {
        Remove-ValeurRegistre -Chemin $Chemin -Nom $Nom
    }
}

