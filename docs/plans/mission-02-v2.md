# Mission 02 V2.0 — Plan de préparation

Spécification : demande utilisateur V2.0 jointe, rapports Mission 01 et Mission 02.
Base : 31b184c. Aucune VM ancienne modifiée ; aucun déploiement réel autorisé.

1. Vérifier en lecture seule le snapshot source et les prérequis réels.
2. Fournir une CLI VirtualBox plan par défaut : doctor, plan, provision,
   start, stop ACPI, snapshot et status ; clones complets indépendants uniquement.
3. Préparer le bootstrap console des clones : interfaces identifiées par MAC,
   identité distincte, clés SSH régénérées, compte technique et empreintes à vérifier.
4. Préparer Ansible distant, protections de ciblage, neuf rôles déclaratifs,
   intranet original, DNS, SSH, nftables avec retour arrière, supervision et Restic.
5. Relier Makefile, contrôles statiques, tests simulés de provisioning et
   recette d’intégration explicite. Aucun test simulé ne prouve une VM réelle.
6. Documenter reconstruction, restauration, démonstration et limites ; inspecter
   les fichiers candidats, vérifier puis conserver les changements localement.

Contrats d’intégration : profil `light` ou `full`, VM `ATLAS-SRV` et `ATLAS-CLI`,
IP .10/.20 sur 192.168.56.0/24, contrôleur Ubuntu .1, NAT carte 1 et host-only
carte 2. Serveur 1024 Mio, client 768 Mio ; seuils 3072/4096 Mio disponibles.
Les scripts de gestion exigent `--apply` et un jeton de confirmation local ;
Ansible exige une autorisation explicite, un inventaire limité et une marque
bootstrap dans les invités. Les secrets ne font jamais partie des fichiers suivis.

Points sensibles à éprouver : clone/source confondus ; DHCP ou interface existante
incohérente ; VM homonyme ; chemin de stockage préexistant ; plan sans mutation ;
perte SSH ; restauration de snapshot réactivant le réseau ; mode check non probant.
