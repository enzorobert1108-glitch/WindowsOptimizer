# Souris : application immediate.
# ---------- Souris : appliquer tout de suite ----------

function Appliquer-Souris {
    param([int]$Vitesse, [int]$Seuil1, [int]$Seuil2)
    try {
        if (-not ('WindowsOptimizer.SourisNative' -as [type])) {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
namespace WindowsOptimizer {
    public static class SourisNative {
        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool SystemParametersInfo(uint action, uint parametre, IntPtr valeur, uint envoi);
    }
}
"@
        }
        $valeurs = New-Object 'int[]' 3
        $valeurs[0] = $Seuil1
        $valeurs[1] = $Seuil2
        $valeurs[2] = $Vitesse
        $pointeur = [Runtime.InteropServices.Marshal]::AllocHGlobal(12)
        try {
            [Runtime.InteropServices.Marshal]::Copy($valeurs, 0, $pointeur, 3)
            # 0x0004 = SPI_SETMOUSE, 0x0002 = avertir les applications.
            [void][WindowsOptimizer.SourisNative]::SystemParametersInfo(0x0004, 0, $pointeur, 0x0002)
        } finally {
            [Runtime.InteropServices.Marshal]::FreeHGlobal($pointeur)
        }
    } catch {
        Ecrire-Journal "Souris : reglage enregistre. Il marchera apres un redemarrage de session."
    }
}

