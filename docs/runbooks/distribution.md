# Livrable reproductible, sans distribuer de machines virtuelles

Le dépôt Git contient scripts, playbooks, inventaires d'exemple,
documentation et tests. Avec une ISO Debian officielle fraîche, VirtualBox
et Ansible sur le contrôleur, un lecteur peut reconstruire un lab indépendant.
Les snapshots historiques sont uniquement des accélérateurs privés. Le parcours de démarrage depuis un ZIP, y compris les clés propres au lecteur et le fichier `.env` d’exemple, figure dans [QUICKSTART](../../QUICKSTART.md). Azure et MCP sont des extensions optionnelles.

Avant une release : exécuter les tests statiques et réels, vérifier le diff
et le scan de secrets, supprimer du périmètre publiable les images disque,
états sauvegardés, caches, clés, mots de passe, historiques privés et captures
non anonymisées. Ne pas placer les VM dans Git LFS ni dans un ZIP de code.

Après validation humaine du commit et du tag, utiliser une archive de sources :
```bash
git archive --format=zip --prefix=ATLAS-IT-LAB/ -o ../ATLAS-IT-LAB-source.zip HEAD
unzip -l ../ATLAS-IT-LAB-source.zip
```
Le ZIP contient seulement les fichiers suivis du commit. Ne pas créer de tag
ni de release publique avant revue et accord. Les versions validées sont disponibles dans les releases GitHub. Les tests de reconstruction et de démonstration doivent être
consignés avec leurs limites, sans prétendre qu'ils ont déjà réussi.
