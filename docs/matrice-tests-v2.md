# Matrice de recette V2

Statut global : **non exécutée sur VM**. Les lignes ci-dessous sont des attentes,
jamais des résultats acquis. Conserver preuves datées et anonymisées dans
`evidence/` après exécution autorisée ; garder inventaires sensibles hors Git.

| Contrôle | Méthode et résultat attendu | Preuve / limite |
| --- | --- | --- |
| Plan sans mutation | doctor/plan/provision sans apply ; aucun changement VirtualBox | Comparer inventaire avant/après ; simulation seule insuffisante |
| Clones complets | UUID/disques distincts, aucun parent différentiel source | Configuration et chaîne de stockage ; anciennes VM préservées |
| Isolation | NAT + host-only, aucune règle NAT forwarding ni bridge | Configuration effective et routes ; pas seulement YAML |
| Identités | UUID/MAC console, hostname, machine-id et clés hôte distincts | Empreintes hors bande ; secret absent |
| Ciblage Ansible | Mauvais jeton, Ubuntu, marque ou IP refusés avant mutation | Journal de refus, inspection des gardes |
| SSH positif | Connexion atlasadmin avec clé et known_hosts strict | Script recette ; ne prouve pas refus mot de passe/root |
| SSH négatif | Mot de passe et root refusés sur cibles connues | Essais contrôlés et configuration effective sshd |
| DNS | Réponse A intranet.atlas.test = .10 depuis client autorisé | Script light/full ; vérifier aussi journaux et écoute |
| HTTP | Statut 200, contenu original attendu et Host correct | Script vérifie 200 ; inspection du contenu à compléter |
| Filtrage positif | SSH/DNS/HTTP depuis réseau autorisé | Sonde et compteurs nftables |
| Filtrage négatif | Depuis vue indépendante interdite, paquets refusés | SKIP sans vue ; service actif et joignable ailleurs, route et compteurs corrélés |
| Persistance | Redémarrage autorisé ; réseau/services/règles conservés | Console et nouvelle recette après redémarrage |
| Supervision | Tâches/timers actifs, résultat et journal d’exécution réels | Ni fichier seul ni timer listé ne prouve l’exécution |
| Sauvegarde | Montage externe réel, snapshot Restic et check réussis | Aucun mot de passe affiché, pas de purge |
| Restauration | Cible isolée neuve, SHA256 témoin identique | Runbook restauration ; aucune écriture production |
| Idempotence | Deux passages Ansible identiques, second changed=0/failed=0 | Récapitulatifs par hôte, exceptions expliquées |
| Reconstruction | Autre clone indépendant, nouveau bootstrap, même recette | Preuves manuelles ; UUID et clés doivent différer |

Une erreur ou un SKIP laisse le contrôle non validé. Un test négatif depuis Ubuntu
`.1` ne représente pas un réseau interdit si `.1` est autorisé. Un timeout n’est
pas une preuve isolée de filtrage : vérifier d’abord le chemin réseau et l’écoute.
`make check` est le mode Ansible check prévu ; `make test` porte les contrôles
locaux et la recette manuelle reste distincte. Le mode check ne vaut pas déploiement.
