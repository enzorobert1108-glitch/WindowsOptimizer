# Comment annuler

1. Dans l'appli : bouton **Tout remettre comme avant**. Il restaure base, avancé, expert (dont WSearch, AllowTelemetry, Nagle TcpAckFrequency/TCPNoDelay), les profils Competitive et Debloat léger, et les applis au démarrage désactivées depuis `sauvegarde-originale.json` (à la racine du dossier WindowsOptimizer). Ne supprime pas ce fichier avant d'avoir remis comme avant.
2. Sans ouvrir l'appli : double-clique **Remettre-Comme-Avant.bat** à la racine, tape OUI. Il restaure le préréglage Fortnite de base. S'il trouve des réglages avancés/expert dans la sauvegarde, il les signale et garde la sauvegarde : utilise alors le bouton dans l'appli.
3. Applis enlevées en Expert : réinstallation depuis le Microsoft Store si Windows a supprimé leurs fichiers.
4. Gros souci Windows : point de restauration créé au début, via « Récupération » dans le menu Démarrer.
5. Redémarre le PC après une remise comme avant.
6. Mise à jour qui se passe mal : l'ancienne version est restaurée automatiquement. Sinon, elle reste dans le dossier `backup-avant-maj-<date>` à la racine : recopie son contenu à la racine de WindowsOptimizer. Tes données (`sauvegarde-originale.json`, `benchmarks.json`, configuration, `demarrage-desactive`) ne sont jamais touchées par la mise à jour.
