# Linux-Ops-Server

![Status](https://img.shields.io/badge/status-in%20progress-yellow)

Ansible-automated configuration and hardening of a fresh Ubuntu 24.04 server: SSH, firewall, patching, monitoring, and tested backup/restore.

## Overview

One playbook takes a freshly installed Ubuntu Server 24.04 LTS to a hardened, monitored, backed-up state. Every role is idempotent (a second run reports `changed=0`), secrets live in Ansible Vault, and recovery is tested rather than assumed.

**Environment:** two Ubuntu Server 24.04 LTS VMs (`dev` and `prod`) on a MacBook Pro hypervisor, managed with Ansible from a control node. Changes are tested on `dev` with `--check --diff` before they are applied to `prod`.

## Roles

| Role | What it does | Status |
|---|---|---|
| `common` | Ansible service account (key-only, sudo) and a non-privileged user, base packages, timezone and NTP, hostname, static IP | :white_check_mark: |
| `ssh_hardening` | Key-only login, root login disabled, `AllowGroups`, login banner | :white_check_mark: |
| `firewall` | `ufw` default-deny inbound; allows SSH and monitoring ports | :white_check_mark: |
| `patching` | Unattended security updates; on-demand patch playbook that reboots only when required | :white_check_mark: |
| `logging` | journald retention, logrotate rules | :white_check_mark: |
| `monitoring` | Netdata as a systemd service, with a disk-over-85% alert | :white_check_mark: |
| `backups` | restic backups with retention rules, run by a systemd timer | :white_check_mark: |

## Validation

| Test | Result |
|---|---|
| Timed rebuild: recreate a VM and run `site.yml` | _TBD_ |
| Idempotency: second run of `site.yml` | _TBD (target: `changed=0`)_ |
| Dev-to-prod promotion: same change tested on `dev`, then applied to `prod` | _TBD_ |
| Restore test: delete a directory, restore with restic | _TBD_ |
| Mock incident: break a service, diagnose, fix, write up | _TBD_ |
| Lynis hardening score | _TBD (before → after)_ |