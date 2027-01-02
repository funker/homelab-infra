# Kurzbefehle. Alles, was Secrets braucht, läuft über "sops exec-env".
SOPS_ENV := sops exec-env secrets/tofu.sops.env
ANSIBLE  := cd ansible &&
# Bereich für OpenTofu: make plan T=proxmox
T ?= proxmox
# Update-Welle oder Hostname: make update W=update_a
W ?= update_a

.PHONY: help init plan apply fmt ping check site lint update-plan update docker-check

help:
	@echo "make init T=proxmox    OpenTofu initialisieren (Backend R2)"
	@echo "make plan T=proxmox    Änderungen anzeigen (ändert nichts)"
	@echo "make apply T=proxmox   Änderungen anwenden"
	@echo "make ping              Ansible erreicht alle Hosts?"
	@echo "make check             Ansible-Trockenlauf mit Diff (ändert nichts)"
	@echo "make site              Ansible scharf ausführen"
	@echo "make update-plan W=update_a  offene Pakete je Gast zeigen"
	@echo "make update W=update_a       Welle oder Gast aktualisieren"
	@echo "make docker-check            kaputte Container finden"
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

update-plan:
	$(ANSIBLE) ansible-playbook playbooks/update.yml -e welle=$(W) --check

update:
	$(ANSIBLE) ansible-playbook playbooks/update.yml -e welle=$(W)

docker-check:
	$(ANSIBLE) ansible-playbook playbooks/docker-check.yml

lint:
	tofu fmt -check -recursive tofu
	$(ANSIBLE) ansible-lint
