# ATLAS MCP — observateur privé

Observateur local distinct de tout autre MCP. Ses trois outils sans argument sont
strictement en lecture seule : statut des six VM ATLAS (trois opérationnelles et trois FRESH), identité SSH publique attendue,
topologie et synthèse des preuves datées. Il n'authentifie aucune connexion SSH,
ne lit aucun secret et ne permet ni shell arbitraire, ni contrôle VirtualBox,
ni lecture de fichier libre. Le statut SSH ne prouve pas la disponibilité HTTP/DNS.
Le lab de démonstration et le lab validé sont mutuellement exclusifs : une
configuration mixte interrompt les sondes d'identité.

## Validation locale

```bash
python3 -m venv private/mcp-venv
private/mcp-venv/bin/python -m pip install -r services/mcp/requirements.txt
python3 -m unittest discover -s services/mcp -p test_server.py
private/mcp-venv/bin/python services/mcp/smoke.py
```

## Connexion privée à ChatGPT

Utiliser [Secure MCP Tunnel](https://developers.openai.com/api/docs/guides/secure-mcp-tunnels),
qui ouvre une connexion HTTPS sortante, sans port entrant, VPN ni exposition SSH.
Créer un tunnel **ATLAS** séparé dans la bonne organisation Platform, associé à
l'espace ChatGPT privé, avec un jeton de runtime à privilège minimal dédié.
L'identifiant de tunnel et le secret runtime ne doivent pas apparaître dans Git.
Les droits d'administration du tunnel ne doivent pas être donnés au runtime.
Créer un lanceur local dans un chemin sans espace (ou correctement cité), puis :

```bash
tunnel-client init --sample sample_mcp_stdio_local --profile atlas-it-lab \
  --tunnel-id TUNNEL_ID_VERIFIE --mcp-command /chemin/prive/atlas-mcp-launcher \
  --health-listen-addr 127.0.0.1:8086
# Provisionner la référence du secret par le mécanisme de sécurité approuvé.
tunnel-client doctor --profile atlas-it-lab --explain
tunnel-client runtimes connect --alias atlas-it-lab --profile atlas-it-lab \
  --tunnel-id TUNNEL_ID_VERIFIE --mcp-command /chemin/prive/atlas-mcp-launcher \
  --runtime-api-key file:/chemin/prive/cle-runtime
tunnel-client runtimes status atlas-it-lab
```

Créer ensuite l'application privée dans ChatGPT, sélectionner explicitement le
nouveau tunnel et vérifier les trois outils découverts. Ne pas modifier le
tunnel Prospect Engine. Arrêter le runtime dès la fin des tests si aucune
supervision continue n'est demandée.

## Recette du 31/12/2026

Tunnel distinct créé, associé au workspace ChatGPT privé, clé dédiée limitée aux droits Tunnels Read/Use, durée sept jours et fichier privé 0600. Aucune permission modèle, fichier ou admin. Connexion du plugin privé et trois appels réussis depuis ChatGPT et le connecteur : état des VM, topologie, synthèse historique. Vérification du changement de mode FRESH vers lab normal sans exposer de clé SSH privée. Les outils ne permettent aucune modification. Le runtime se stoppe avec `tunnel-client runtimes stop atlas-it-lab` ; garder le HP connecté pour la démonstration et renouveler la clé avant expiration si nécessaire.
