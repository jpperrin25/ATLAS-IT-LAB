SHELL := /bin/bash
.DEFAULT_GOAL := help
PROFILE ?= light
CONFIRM ?=
ARGS ?=
SSH_KEY ?= $(HOME)/.ssh/atlas_it_lab
KEY ?= $(SSH_KEY).pub
KNOWN_HOSTS ?= $(HOME)/.ssh/atlas_it_lab_known_hosts
BACKUP ?= no
ifeq ($(filter $(PROFILE),light full segmented),)
$(error PROFILE doit être light, full ou segmented)
endif
ifeq ($(BACKUP),yes)
BACKUP_ARGS :=
else
BACKUP_ARGS := --skip-tags backup
endif
.PHONY: help doctor plan plan-gateway provision start stop snapshot status bootstrap deploy check-deploy test lint check check-strict
help:
	@printf '%s\n' 'plan-gateway : plan du futur réseau segmenté' 'doctor/status : audit en lecture seule' 'plan/provision/start/stop/snapshot : simulation par défaut ; ARGS="--apply --confirm ATLAS-IT-LAB" pour agir' 'bootstrap : procédure console (aucune mutation automatique)' 'deploy/check-deploy : CONFIRM=ATLAS-IT-LAB, KEY=... ; BACKUP=yes uniquement après préparation' 'test : recette en plan par défaut, mêmes ARGS pour sondes réelles' 'lint/check/check-strict : contrôles statiques'
doctor provision start stop snapshot status:
	@if [[ "$(PROFILE)" == segmented ]]; then echo 'V3 : opérations VirtualBox manuelles uniquement, consulter make plan-gateway' >&2; exit 64; fi
	bash scripts/lab.sh $@ --profile "$(PROFILE)" $(ARGS)
plan:
	@if [[ "$(PROFILE)" == segmented ]]; then python3 scripts/virtualbox/plan-segmented.py; else bash scripts/lab.sh plan --profile "$(PROFILE)" $(ARGS); fi
plan-gateway:
	python3 scripts/virtualbox/plan-segmented.py
bootstrap:
	@echo 'PLAN : console des clones seulement ; voir docs/runbooks/bootstrap-v2.md ou bootstrap-v3.md'
	@echo 'Relever UUID et MAC avec make status, préparer clé publique et comparer empreintes SSH.'
deploy check-deploy:
	@if [[ "$(CONFIRM)" != ATLAS-IT-LAB ]]; then echo 'CONFIRM=ATLAS-IT-LAB requis après bootstrap et vérification SSH' >&2; exit 64; fi
	@test -r "$(SSH_KEY)" || { echo 'Clé SSH privée dédiée illisible' >&2; exit 66; }
	@test -r "$(KEY)" || { echo 'Clé publique dédiée illisible' >&2; exit 66; }
	@test -s "$(KNOWN_HOSTS)" || { echo 'Fichier known_hosts dédié absent ou vide' >&2; exit 66; }
	cd ansible && ANSIBLE_SSH_ARGS="-o StrictHostKeyChecking=yes -o IdentitiesOnly=yes -o UserKnownHostsFile='$(KNOWN_HOSTS)' -o GlobalKnownHostsFile=/dev/null" ansible-playbook -i "inventories/$(PROFILE)/hosts.yml" site.yml $(if $(filter check-deploy,$@),--check --diff,) $(BACKUP_ARGS) -e "atlas_deploy_confirm=ATLAS-IT-LAB" -e "ansible_ssh_private_key_file=$(SSH_KEY)" -e "atlas_admin_public_key_file=$(KEY)" -e "atlas_known_hosts_file=$(KNOWN_HOSTS)" $(ARGS)
test:
	ATLAS_SSH_KEY="$(SSH_KEY)" ATLAS_KNOWN_HOSTS_FILE="$(KNOWN_HOSTS)" bash tests/integration/recipe.sh --profile "$(PROFILE)" $(ARGS)
lint check:
	PYTHONDONTWRITEBYTECODE=1 bash scripts/diagnostics/validate.sh
check-strict:
	PYTHONDONTWRITEBYTECODE=1 bash scripts/diagnostics/validate.sh --strict
