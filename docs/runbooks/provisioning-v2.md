# Provisioning V2 — procédure préparée

Aucune étape de mutation n’a été exécutée. Commencer en lecture seule depuis la
racine du dépôt :

```sh
scripts/lab.sh doctor --profile light
scripts/lab.sh plan --profile light
scripts/lab.sh provision --profile light
```

La dernière commande montre le plan par défaut. Les actions futures nécessitent
ensemble `--apply --confirm ATLAS-IT-LAB`. L’autorisation de préparation présente
n’autorise pas leur exécution. La CLI propose aussi `start`, `stop` (ACPI),
`snapshot` et `status`, pour les seules VM du lab. Un arrêt ACPI demande un contrôle
d’état ultérieur ; ne pas forcer une extinction pour obtenir un succès apparent.

1. Relever mémoire disponible, espace, versions, UUID et état des anciennes VM.
   Préserver les cinq VM et leurs snapshots, y compris l’état saved de vm-client.
   L’archivage des anciennes VM est une opération distincte, non réalisée ici.
2. Recontrôler routes, IPv4, VPN et sous-réseaux Docker. Examiner DHCP VirtualBox
   et interfaces host-only ensemble. L’état audité comporte un DHCP vboxnet0 sans
   interface retournée : résoudre cette incohérence sans mutation implicite.
3. Vérifier en lecture seule le snapshot `DAY05-00-DEBIAN-FRESH` de
   `DAY05-ANSIBLE-SERVER`. Vérifier Debian minimal, pas seulement le nom du
   snapshot. Arrêter si absent ou inadéquat. Choisir explicitement, si nécessaire,
   `DAY03-BASE-DEBIAN13` ou une ISO Debian locale et documenter la provenance.
4. Examiner le plan : noms ATLAS-SRV/ATLAS-CLI, nouveaux UUID, destination neuve,
   disques complets indépendants, NAT carte 1 sans redirection, host-only carte 2.
   Refuser une VM homonyme ou une destination existante. Ne pas modifier la source.
5. Lors d’une mission autorisée, provisionner light puis vérifier chaque résultat.
   Comparer UUID, chemin de disque et absence de parent avec le plan. Conserver
   ces preuves privées. Ajouter full seulement après une nouvelle mesure RAM.
6. Effectuer le bootstrap console du [runbook Ansible](ansible-distant-v2.md),
   avant toute connexion de confiance. Vérifier la séparation des identités,
   adresses MAC, machine-id et clés hôte.
7. Tester les services puis créer un snapshot nommé et justifié si autorisé.
   Un snapshot ne remplace jamais une sauvegarde externe vérifiée.

Reconstruction indépendante : conserver configuration et preuves, puis préparer
une autre destination neuve et un clone complet de la source validée. Refaire le
bootstrap et les deux passages Ansible. Comparer les résultats fonctionnels, pas
les UUID ni les clés (qui doivent différer). Ne pas supprimer le premier lab pour
faire cette démonstration. Sur cet hôte contraint, reconstruire séquentiellement.
Une restauration de snapshot peut réactiver d’anciens paramètres réseau : isoler
les cartes avant le premier démarrage et réexaminer l’identité.
