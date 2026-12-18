# Chargement de src/Resources/tweaks.json et du profil Fortnite.
# Si la lecture echoue, l'interface garde les textes de secours du XAML.
function Lire-DefinitionsTweaks {
    $chemin = Join-Path $script:Racine 'src\Resources\tweaks.json'
    try {
        $objet = Get-Content -Path $chemin -Raw -Encoding UTF8 | ConvertFrom-Json
        $table = @{}
        foreach ($tweak in $objet.tweaks) { $table[$tweak.id] = $tweak }
        $script:DefinitionsTweaks = $table
        $script:DefinitionsListe = @($objet.tweaks)
        return $true
    } catch {
        $script:DefinitionsTweaks = @{}
        $script:DefinitionsListe = @()
        return $false
    }
}

function Lire-ProfilFortnite {
    $chemin = Join-Path $script:Racine 'src\WindowsOptimizer.Core\Profiles\Fortnite.json'
    try {
        return (Get-Content -Path $chemin -Raw -Encoding UTF8 | ConvertFrom-Json)
    } catch {
        return $null
    }
}

function Get-DefinitionTweak {
    param([string]$Id)
    if ($null -ne $script:DefinitionsTweaks -and $script:DefinitionsTweaks.ContainsKey($Id)) {
        return $script:DefinitionsTweaks[$Id]
    }
    return $null
}
