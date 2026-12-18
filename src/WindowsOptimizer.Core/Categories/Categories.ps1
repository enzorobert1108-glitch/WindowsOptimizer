﻿# Categories des tweaks, dans l'ordre d'affichage.
function Get-Categories {
    return @(
        @{ Id = 'base';       Nom = 'Réglages de base' }
        @{ Id = 'fortnite';   Nom = 'Fortnite' }
        @{ Id = 'profils';    Nom = 'Profils en un clic et configuration' }
        @{ Id = 'avance';     Nom = 'Avancé : à tester' }
        @{ Id = 'expert';     Nom = 'Expert' }
        @{ Id = 'nvidia';     Nom = 'Opti NVIDIA (à cocher dans le panneau)' }
        @{ Id = 'amd';        Nom = 'AMD (guidé)' }
        @{ Id = 'intel';      Nom = 'Intel (guidé)' }
        @{ Id = 'processeur'; Nom = 'Opti processeur' }
        @{ Id = 'diagnostic'; Nom = 'Diagnostic : les grosses pertes' }
        @{ Id = 'mesures';    Nom = 'Benchmark et températures' }
        @{ Id = 'pilotes';    Nom = 'Pilotes officiels' }
        @{ Id = 'reseau';     Nom = 'Réseau' }
        @{ Id = 'disque';     Nom = 'Santé du disque' }
        @{ Id = 'refuse';     Nom = 'Refusés, expliqués' }
    )
}
