SHELL := /bin/bash
.DEFAULT_GOAL := help
.PHONY: help check check-strict
help:
	@echo "check : contrôles disponibles ; check-strict : tous les outils requis"
check:
	bash scripts/diagnostics/validate.sh
check-strict:
	bash scripts/diagnostics/validate.sh --strict
