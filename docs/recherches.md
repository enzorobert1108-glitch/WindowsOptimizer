# Recherches et verdicts

Résumé honnête, sans promesse de FPS garantie. Le gain dépend du PC et du jeu.

## Les grosses pertes souvent ratées

- **XMP/EXPO éteint** : RAM à 2133/2400 (DDR4) ou 4800 (DDR5) alors que les barrettes peuvent plus. Gains mesurés environ 2 à 15 % selon CPU/jeu, surtout jeux limités par le processeur. Guide BIOS dans l'appli : Del/F2, profil XMP/EXPO/DOCP 1, F10, jamais les voltages.
- **Écran bloqué à 60 Hz** alors qu'il fait 144/240 Hz : perte énorme de fluidité. Le diagnostic affiche les Hz actuels.
- **Pilote graphique vieux** : bugs et performances en moins. Source officielle NVIDIA/AMD/Intel seulement.
- **Fortnite** : mode de rendu Performance = plus gros levier. Puis Reflex On + Boost, plein écran, VSync off, distance Proche/Moyenne (pas Épique), textures/meshes Faible, résolution 3D 100 %.

## Mesuré dans un benchmark de 19 réglages

- Indexation Windows qui travaille en arrière-plan : gros bruit, micro-saccades.
- Power Throttling désactivé sur l'exe du jeu et Win32PrioritySeparation=40 : ont aidé les 1 % / 0,1 % lows dans ce test.
- Forcer le timer à 0,5 ms : aucun gain.
- Empêcher les cœurs de dormir (IDLEDISABLE / core parking forcé) : perte de Turbo et de FPS.

## Variable, à tester

- **HAGS** : effet faible/variable selon GPU/jeu, parfois saccades. Obligatoire pour DLSS Frame Generation. Tester les deux sens.
- **MPO** : désactiver seulement si scintillement/stutter en fenêtré ou multi-écran.
- **Optimisations jeux fenêtrés Windows 11** : peuvent réduire la latence des jeux DX10/DX11 fenêtrés/bordure.
- **VBS / Intégrité de la mémoire** : jusqu'à environ 5 % en moyenne, plus en jeu très processeur, parfois presque rien sur PC récent. Compromis sécurité, jamais coupé par l'appli.

## Placebo ou pire

Nagle, MMCSS SystemResponsiveness=0, supprimer le fichier d'échange, forcer HPET, désactiver IPv6, la plupart des « tweaks registre » copiés partout, debloat agressif et services coupés au hasard.
