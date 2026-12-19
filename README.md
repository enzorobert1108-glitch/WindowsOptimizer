# WindowsOptimizer

![Aperçu de l'application](docs/apercu.png)

**Optimise ton PC Windows pour le jeu, en français simple, sans rien casser.**
172 optimisations au catalogue : 98 appliquées par l'app (toutes réversibles),
48 guidées pas à pas, 11 en lecture seule, 15 refusées et expliquées.
Détection automatique de ton PC (processeur, carte NVIDIA/AMD/Intel, RAM,
portable ou fixe, écran, disque), benchmark avant/après, profils Fortnite et
Competitive, debloat par appli, services et tâches optionnels, réseau,
mémoire, démarrage. Menu sur le côté, thème sombre, gros boutons :
**Détecter → Sauvegarde → Appliquer**, rien ne s'applique tout seul.

> ⚠️ **Avertissement honnête** : aucune promesse de FPS, le gain dépend de ton
> PC et du jeu. Tu utilises ce logiciel à tes risques : crée le point de
> restauration proposé avant d'appliquer, teste un réglage à la fois quand
> c'est marqué « à tester », et utilise **Tout remettre comme avant** si
> c'est pire. Les réglages dangereux (couper Defender, VBS, SmartScreen,
> Secure Boot, le fichier d'échange, HPET, overclock) sont refusés et
> expliqués, jamais appliqués.

## Nouveautés v5.3.1

Renommage complet : l'application s'appelle désormais **WindowsOptimizer**
partout (interface, zip, documentation). Aucun changement de fonctions.
Les anciennes sauvegardes et configurations exportées restent compatibles :
la restauration et l'import continuent de fonctionner.

## Installation en un clic

1. Onglet **Releases** de ce dépôt → dernière version → télécharge
   `WindowsOptimizer.zip`.
2. Dézippe dans un dossier sur ton Bureau ou dans Documents
   (évite Program Files).
3. Double-clique `Lancer-WindowsOptimizer.bat`
   (ou `WindowsOptimizer.exe` **dans le dossier**, ne le déplace pas seul).
4. Clique **DÉTECTER MON PC**, crée le point de restauration, vérifie les
   cases recommandées, puis **Appliquer**.

Windows peut afficher un avertissement SmartScreen car l'app n'est pas signée
(la signature coûte cher) : « Informations complémentaires » →
« Exécuter quand même ». Le code source est entièrement lisible dans ce dépôt.

## Sécurité et réversibilité

- Chaque valeur d'origine est sauvegardée **avant** le premier changement
  (y compris « la valeur n'existait pas ») ; si la sauvegarde échoue, le
  changement est refusé.
- **Tout remettre comme avant** restaure base + avancé + expert + démarrage.
- Confirmation avec la liste exacte avant chaque profil et avant l'Expert.
- Expert décoché par défaut, jamais appliqué en silence.
- Aucune donnée envoyée nulle part, aucun compte, aucun token.
- Mise à jour automatique depuis ce dépôt GitHub, seulement après ta
  confirmation, ancienne version gardée en backup.

## FAQ

**Ça va me donner combien de FPS ?** Personne ne peut le promettre. Sur un
petit PC saturé par les applis en fond, le gain peut être réel ; sur un gros
PC déjà propre, presque rien. Le benchmark intégré et tes FPS en jeu, même
scène avant/après, sont les seuls juges.

**C'est un virus ?** Non : code source lisible ici, compilé par GitHub
Actions depuis ce même code. SmartScreen avertit parce que l'exe n'est pas
signé, pas parce qu'il est détecté.

**Ça casse Windows ?** Les réglages appliqués sont réversibles et sauvegardés.
Évite juste de cocher tout l'Expert d'un coup : services coupés = fonctions
coupées (imprimante, Bluetooth, Xbox...), c'est écrit sous chaque case.

**Portable ou fixe, NVIDIA ou AMD ?** La détection adapte les recommandations :
plan performances décoché sur portable (batterie/chaleur), sections
NVIDIA/AMD/Intel selon ta carte, fond coupé recommandé si RAM faible.

**Comment signaler un bug ?** Onglet **Issues** de ce dépôt, modèle
« Signaler un bug » : version de l'app, ton PC, ce que tu as coché, message
d'erreur exact ou capture.

## Licence

MIT — voir [LICENSE](LICENSE). Copyright (c) 2026 enzorobert1108-glitch.

---

## Lancer

1. Dézippe, mets le dossier `WindowsOptimizer` sur le Bureau ou dans Documents.
2. Double-clique `Lancer-WindowsOptimizer.bat`.
3. Clique **DÉTECTER MON PC**, crée le point de restauration, vérifie les cases, puis Appliquer. La détection n'applique rien toute seule.
4. Fortnite sans l'appli : `Opti-Fortnite-ToutSeul.bat`. Annuler : `Remettre-Comme-Avant.bat` ou le bouton dans l'appli.

Si Windows affiche un avertissement (script non signé) : « Informations complémentaires » puis « Exécuter quand même ».

## Version compilée (.exe)

GitHub compile le logiciel tout seul à chaque envoi de code sur `main`
(workflow `.github/workflows/compiler.yml`, PS2EXE sur un runner Windows).
Rien à compiler sur ton PC.

Où récupérer l'exe compilé :

- **Releases** (le plus simple) : sur la page du dépôt, onglet **Releases**,
  télécharge `WindowsOptimizer.zip` de la dernière version.
- **Actions** : onglet **Actions** > dernier run « Compiler WindowsOptimizer »
  en vert > section **Artifacts** > `WindowsOptimizer-exe`.

Dézippe, puis double-clique `WindowsOptimizer.exe` **dans le dossier**.
Attention : l'exe charge les fichiers de `src/` à côté de lui (interface,
catalogue, scripts d'élévation admin), donc **ne déplace pas l'exe tout
seul** hors du dossier, il ne marchera pas. Le lanceur
`Lancer-WindowsOptimizer.bat` reste utilisable dans le même dossier.

L'exe n'est **pas signé** : SmartScreen peut afficher « Windows a protégé
votre ordinateur ». Clique « Informations complémentaires » puis
« Exécuter quand même » si tu fais confiance au dépôt. Tant que le premier
build GitHub Actions n'a pas tourné et que l'exe n'a pas été lancé sur un
vrai Windows, la version compilée est **non testée** : le premier build et
le premier lancement sont le vrai test.

## Fonctionnalités

- **Détection auto** : processeur, cœurs/threads, portable/fixe, RAM/vitesse/barrettes, GPU + vendeur + pilote, Hz écran, Windows, disque. Résumé « Ton PC : ... », problèmes détectés, cases recommandées cochées sans rien appliquer.
- **Diagnostic grosses pertes** (lecture seule) : XMP/EXPO possible, écran 60 Hz, pilote vieux, processus lourds, VBS, guide BIOS.
- **Base** : Mode Jeu, capture, plan performances, souris, transparence, notifications.
- **Fortnite** : gros bouton préréglage + liste jeu corrigée (Performance, Reflex On + Boost, distance Proche/Moyenne) + script tout seul.
- **Avancé à tester** : HAGS on/off, plan Performances optimales, effets visuels, USB/PCIe, Win32PrioritySeparation=40, Power Throttling Fortnite, MPO.
- **Opti NVIDIA** guidé : détection, bouton panneau, liste exacte des paramètres 3D globaux, copie presse-papiers. Équivalents AMD/Intel affichés.
- **Opti processeur** : plan, throttling, priorité, processus, chipset, XMP/EXPO, SMT, core parking à éviter, température.
- **Expert** (79 cases, confirmation séparée, état actuel affiché sous chaque case quand Windows le donne, sinon « inconnu ») : interface, services optionnels dont indexation Windows Search (WSearch, recherche de fichiers plus lente), télémétrie réduite AllowTelemetry = 0 (Windows peut ignorer sur les éditions grand public) et DiagTrack, tâches télémétrie, debloat par appli, réseau (Nagle TcpAckFrequency=1 + TCPNoDelay=1, throttling, économie carte, DNS), mémoire (compression, purge standby), CPU (core parking, throttling global, MMCSS=10, timer global).
- **Profils en un clic** : Competitive / Faible latence (capture, effets visuels, notifications, plan performances, Nagle, SysMain) et Debloat léger (SysMain, WSearch, AllowTelemetry, DiagTrack), confirmation listant exactement ce qui change et ce qui est déjà fait, échec d’un élément journalisé sans bloquer les autres.
- **Export / import de configuration** : JSON des cases cochées base/avancé/expert + profil choisi, aucun secret ; l’import coche seulement les ids connus, ignore les inconnus en le disant, et n’applique rien tout seul.
- **Benchmark avant/après** : test processeur, mémoire et disque (fichier temporaire de 64 Mo supprimé après), résultats datés dans `benchmarks.json`, comparaison avant/après. Synthétique : ne remplace pas les FPS en jeu.
- **Températures** : lecture seule via les sources Windows disponibles, « non disponible sur ce PC » proprement si absent, seuils et conseils poussière/ventilation. Aucune valeur inventée, aucun téléchargement.
- **Test réseau** : Ethernet/Wi-Fi, ping box + 1.1.1.1 + 8.8.8.8, verdict simple, conseil câble. Lecture seule, aucun changement sans la case DNS Expert.
- **Gestionnaire de démarrage** : désactiver/réactiver tes entrées HKCU et raccourcis Startup utilisateur avec sauvegarde et confirmation ; HKLM et raccourcis communs en lecture seule ; avertissement renforcé pour pilotes/antivirus.
- **Pilotes officiels** : boutons NVIDIA/AMD/Intel selon le matériel détecté, rappel chipset. Pages officielles seulement, aucun téléchargement automatique.
- **Santé du disque** : place libre, SSD/HDD, SMART résumé si disponible, TRIM, alerte disque presque plein, bouton vers l'outil Windows. Aucune défragmentation forcée sur SSD.
- **Catalogue complet** (172 entrées : 98 appliquées, 48 guidées, 11 lecture seule, 15 refusées) généré depuis `src/Resources/tweaks.json` : appliqué / guidé / lecture seule / refusé, avec impact et risque.
- **Mise à jour automatique** : `version.json` à la racine (version 5.3.1, dépôt `enzorobert1108-glitch/WindowsOptimizer`), bouton **Vérifier les mises à jour** + vérification discrète au lancement (journal/texte, aucun popup, timeout court). Confirmation avant tout téléchargement, zip GitHub téléchargé seulement si une version plus récente existe, ancienne version gardée dans un dossier `backup-avant-maj-<date>`, données préservées (`sauvegarde-originale.json`, `benchmarks.json`, configuration exportée, `demarrage-desactive`, journal), restauration automatique de l'ancienne version si ça échoue, relance proposée. Jamais forcée ni silencieuse. **Limite : dépôt privé ou pas encore accessible = mise à jour auto impossible sans le rendre public** ; aucun token n'est demandé ni stocké.
- **Restauration** : valeurs d'origine sauvegardées avant changement, « Tout remettre comme avant » couvre base + avancé + expert + démarrage.

Jamais appliqué : Defender, VBS, SmartScreen, mitigations, Secure Boot/TPM, fichier d'échange, HPET, overclock/voltages. Voir `docs/securite.md`.

## Structure

```
WindowsOptimizer/
├── Lancer-WindowsOptimizer.bat
├── Opti-Fortnite-ToutSeul.bat
├── Remettre-Comme-Avant.bat
├── version.json
├── README.md
├── LISEZ-MOI.txt
├── docs/ (recherches, securite, annuler, catalogue)
└── src/
    ├── WindowsOptimizer.WPF/ (Views/MainWindow.xaml, ViewModels, Models, Commands, Services)
    ├── WindowsOptimizer.Core/ (Tweaks, Repositories, Services, Models, Categories, Profiles, Utils)
    └── Resources/tweaks.json
```

L'interface charge réellement `Views/MainWindow.xaml` et lit `src/Resources/tweaks.json`
pour les noms, explications, impacts, la liste NVIDIA, les cases Expert et le catalogue,
avec textes de secours si le JSON est illisible. Le profil Fortnite est dans
`src/WindowsOptimizer.Core/Profiles/Fortnite.json`, lu par l'appli et le script tout seul.

## Limites honnêtes

Codé et contrôlé (JSON/XAML valides, contrôles, équilibres, scan), mais pas testé sur un vrai Windows ni contre le vrai dépôt tant qu'il n'existe pas / n'est pas public : le premier lancement est le vrai test. Aucune promesse de FPS.
