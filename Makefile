# Kurzbefehle. Alles, was Secrets braucht, läuft über "sops exec-env".
SOPS_ENV := sops exec-env secrets/tofu.sops.env
ANSIBLE  := cd ansible &&
# Bereich für OpenTofu: make plan T=proxmox
T ?= proxmox

.PHONY: help init plan apply fmt ping check site lint

help:
	@echo "make init T=proxmox    OpenTofu initialisieren (Backend R2)"
	@echo "make plan T=proxmox    Änderungen anzeigen (ändert nichts)"
	@echo "make apply T=proxmox   Änderungen anwenden"
	@echo "make ping              Ansible erreicht alle Hosts?"
	@echo "make check             Ansible-Trockenlauf mit Diff (ändert nichts)"
	@echo "make site              Ansible scharf ausführen"
	@echo "make lint              Formatierung und Linter"

init:
	$(SOPS_ENV) 'tofu -chdir=tofu/$(T) init -backend-config=../backend.hcl'

plan:
	$(SOPS_ENV) 'tofu -chdir=tofu/$(T) plan'

apply:
	$(SOPS_ENV) 'tofu -chdir=tofu/$(T) apply'

fmt:
	tofu fmt -recursive tofu

ping:
	$(ANSIBLE) ansible-playbook playbooks/ping.yml

check:
	$(ANSIBLE) ansible-playbook playbooks/site.yml --check --diff

site:
	$(ANSIBLE) ansible-playbook playbooks/site.yml --diff

lint:
	tofu fmt -check -recursive tofu
	$(ANSIBLE) ansible-lint
