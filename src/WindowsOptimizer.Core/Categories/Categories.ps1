# Categories des tweaks, dans l'ordre d'affichage.
function Get-Categories {
    return @(
        @{ Id = 'base';       Nom = 'Reglages de base' }
        @{ Id = 'fortnite';   Nom = 'Fortnite' }
        @{ Id = 'profils';    Nom = 'Profils en un clic et configuration' }
        @{ Id = 'avance';     Nom = 'Avance : a tester' }
        @{ Id = 'expert';     Nom = 'Expert' }
        @{ Id = 'nvidia';     Nom = 'Opti NVIDIA (a cocher dans le panneau)' }
        @{ Id = 'amd';        Nom = 'AMD (guide)' }
        @{ Id = 'intel';      Nom = 'Intel (guide)' }
        @{ Id = 'processeur'; Nom = 'Opti processeur' }
        @{ Id = 'diagnostic'; Nom = 'Diagnostic : les grosses pertes' }
        @{ Id = 'mesures';    Nom = 'Benchmark et temperatures' }
        @{ Id = 'pilotes';    Nom = 'Pilotes officiels' }
        @{ Id = 'reseau';     Nom = 'Reseau' }
        @{ Id = 'disque';     Nom = 'Sante du disque' }
        @{ Id = 'refuse';     Nom = 'Refuses, expliques' }
    )
}
