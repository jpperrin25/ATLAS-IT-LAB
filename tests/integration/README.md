# Recette d’intégration V2

`./tests/integration/recipe.sh --profile light` imprime seulement un plan,
sans connexion. Aucun test réel n’a été exécuté dans cette mission. Les contrôles
statiques et les simulations VirtualBox ne constituent pas une recette réseau.

Après autorisation séparée de déploiement, bootstrap et empreintes vérifiées :

```sh
./tests/integration/recipe.sh --apply --confirm ATLAS-IT-LAB --profile light
# Ou full si les deux invités sont réellement prêts.
```

Le script exige ssh, timeout, dig et curl sur Ubuntu ; full exige dig/curl sur
atlas-cli. SSH utilise la clé `~/.ssh/atlas_it_lab` et le fichier de confiance
`~/.ssh/atlas_it_lab_known_hosts`, avec vérification stricte et délais bornés.
Le jeton n’est pas un secret. Aucune clé ni aucun mot de passe n’est affiché.

Codes : 0 = plan affiché ; 1 = échec de sonde ; 2 = sondes positives réussies mais
recette incomplète ; 64 = usage/confirmation invalide ; 66 = fichiers manquants ;
69 = dépendance absente. Un échec SSH ou timeout conserve son code non nul.
Ne pas traiter 0 en mode plan ou 2 comme une preuve de recette complète.

Le script contrôle hostname/marque via SSH, réponse DNS exacte et statut HTTP
200. Il ne valide pas à lui seul contenu de page, filtrage, supervision,
sauvegarde, restauration ni idempotence. Ces preuves figurent dans
[la matrice](../../docs/matrice-tests-v2.md). Une vue réseau interdite indépendante
est nécessaire pour un test négatif probant. Ne pas modifier le réseau de l’hôte
ou exposer un port publiquement pour fabriquer cette vue. Un port fermé peut
signifier service arrêté ou absence d’écoute ; corréler écoute, accès positif,
routage et compteurs nftables avant de conclure à un filtrage effectif.
