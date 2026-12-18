# Journal affiche dans l'interface + test admin.
function Ecrire-Journal {
    param([string]$Message)
    $heure = Get-Date -Format 'HH:mm:ss'
    $ligne = "[$heure] $Message"
    if ($null -ne $script:JournalBox) {
        $script:JournalBox.AppendText($ligne + "`r`n")
        $script:JournalBox.ScrollToEnd()
    } else {
        Write-Host $ligne
    }
}

function Test-Admin {
    $identite = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identite)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
