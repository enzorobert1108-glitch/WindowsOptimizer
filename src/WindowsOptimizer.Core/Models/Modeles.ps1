# Petits modeles partages (hashtables documentees).
# Diagnostic : @{ Resume; Alertes; RamVitesse; RamGo; Hz; VendeurGpu; Portable; PiloteAgeJours }
# Tweak      : @{ id; nom; categorie; explication; impact; risque; reversible; redemarrageRequis }
function New-DiagnosticVide {
    return @{
        Resume = ''; Alertes = @(); RamVitesse = 0; RamGo = 0; Hz = 0
        VendeurGpu = 'Inconnu'; Portable = $false; PiloteAgeJours = -1
        VbsActif = $false; ProcessusLourds = @()
    }
}
