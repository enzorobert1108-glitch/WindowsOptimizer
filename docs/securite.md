# Sécurité

## Jamais appliqué par WindowsOptimizer

Désactiver Windows Defender, VBS/Intégrité de la mémoire, SmartScreen, mitigations Spectre/Meltdown, Secure Boot/TPM, fichier d'échange, HPET/bcdedit, overclock, voltages, affinité CPU forcée, MSI mode forcé, P-State forcé. Ils sont expliqués dans le catalogue avec le compromis quand il est connu. Pour VBS, le bouton ouvre la Sécurité Windows : tu décides toi-même.

## Appliqué seulement avec confirmation et sauvegarde

- Base et Avancé : valeurs d'origine sauvegardées dans `sauvegarde-originale.json` à la racine avant le premier changement.
- Expert : confirmation séparée. Services optionnels un par un dont WSearch (type de démarrage et état sauvegardés, recherche de fichiers plus lente), AllowTelemetry = 0 avec valeur d'origine ou absence sauvegardée (Windows peut ignorer sur les éditions grand public), tâches télémétrie une par une (état sauvegardé), debloat par appli pour le compte actuel (réinstallation via Microsoft Store), réseau dont Nagle TcpAckFrequency=1 + TCPNoDelay=1, mémoire/CPU avec valeurs d'origine sauvegardées.
- Profils Competitive et Debloat léger : confirmation listant exactement les changements, réutilisent les mêmes fonctions et sauvegardes, échec d'un élément journalisé sans bloquer les autres.
- Export/import de configuration : JSON des cases cochées et du profil choisi, aucun secret ; import limité aux ids connus, inconnus ignorés et signalés, aucune application automatique.
- Jamais Defender, Windows Update, audio ou réseau essentiel.

## NVIDIA / AMD / Intel

Les réglages pilote vivent dans le profil du pilote. L'appli ouvre le panneau et guide, elle ne force rien par registre/NVAPI fragile et ne télécharge aucun outil externe.

## Mise à jour automatique

Vérification en lecture seule du fichier `version.json` du dépôt GitHub `enzorobert1108-glitch/WindowsOptimizer` (timeout court, échec silencieux journalisé au lancement). Aucun téléchargement ni installation sans confirmation explicite. Ancienne version déplacée dans un dossier `backup-avant-maj-<date>` avant remplacement, données utilisateur préservées (`sauvegarde-originale.json`, `benchmarks.json`, configuration exportée, `demarrage-desactive`, journal), restauration automatique de l'ancienne version en cas d'échec. Dépôt privé ou inaccessible : message clair, aucun token demandé, aucun secret stocké ; la mise à jour auto exige un dépôt public.
