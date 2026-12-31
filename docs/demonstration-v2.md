# Démonstration et entretien V2

Cette mission livre une préparation reproductible, pas un laboratoire déjà
exécuté. Ne présenter aucune capture fictive ni transformer un test statique en
preuve de service disponible. Aucune VM lancée, intégration exécutée ou
restauration validée pendant cette préparation.

Déroulé pour une future séance autorisée :

1. Montrer le diagramme, le rôle distinct d’Ubuntu et les budgets light/full.
   Expliquer pourquoi les 1,9 Gio disponibles observés interdisent un démarrage
   immédiat selon les seuils retenus ; remesurer avant la séance.
2. Montrer doctor et plan, l’inventaire des anciennes VM préservées, la source
   minimale vérifiée et le choix de clones complets indépendants. Distinguer plan
   et action explicitement confirmée. Montrer le refus d’une cible incorrecte.
3. Montrer les preuves console UUID/MAC/empreintes et l’inventaire Debian. Ne pas
   projeter de clé privée, mot de passe, adresse personnelle ou fichier sensible.
4. Présenter syntax-check, check puis, si autorisé, déploiement et second passage
   idempotent. Montrer nouvelle session SSH et accès DNS/HTTP, pas seulement Ansible.
5. Exécuter la recette du profil choisi et commenter son statut partiel. Présenter
   honnêtement le SKIP filtrage si aucune vue interdite indépendante n’est prête.
6. Montrer snapshot Restic, contrôle du dépôt et restauration isolée avec SHA256.
   Finir par les preuves de reconstruction propre, ou leur statut non exécuté.

Questions techniques à préparer :

- Pourquoi un clone complet plutôt qu’un clone lié ? Quels fichiers restent
  nécessaires après suppression hypothétique de la source ?
- Pourquoi NAT et host-only, et pourquoi aucune passerelle sur host-only ?
- Comment expliquer un DHCP actif sans interface retournée et éviter un conflit ?
- Comment prouver l’identité d’un hôte SSH après clonage ou restauration ?
- Quelles limites du mode Ansible check et comment démontrer l’idempotence ?
- Comment éviter de configurer Ubuntu ou une ancienne VM avec un mauvais inventaire ?
- Pourquoi un timeout ou un port fermé ne démontre-t-il pas une règle nftables ?
- Quelle différence entre snapshot VirtualBox, sauvegarde externe et restauration ?
- Comment vérifier qu’un support externe absent ne provoque pas une sauvegarde locale ?
- Comment récupérer une connexion après une règle pare-feu erronée ?
- Quelles preuves restent à obtenir avant de déclarer Mission 03 opérationnelle ?

Éléments d’évaluation : capacité à reproduire, expliquer une limite, protéger les
anciennes VM, retrouver une panne via journaux et revenir à un état connu. Les
résultats attendus sont détaillés dans [la matrice](matrice-tests-v2.md).
