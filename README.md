# Linux-Ops-Server

![Status](https://img.shields.io/badge/status-complete-brightgreen)
![CI](https://github.com/holland97/Linux-Ops-Server/actions/workflows/ci.yml/badge.svg)

Ansible automation for hardening, monitoring, and backing up Ubuntu Server.

## Overview

One playbook takes a freshly installed Ubuntu Server 26.04 LTS to a hardened, monitored, backed-up state. Every role is idempotent (a second run reports `changed=0`), secrets live in Ansible Vault, and recovery is tested rather than assumed.

**Environment:** two VMs (`dev` and `prod`) running Ubuntu Server 26.04.1 LTS in VirtualBox on a MacBook Pro, managed with Ansible from an Ubuntu control node. Changes are tested on `dev` first, then applied to `prod`.

## Architecture

```mermaid
flowchart TB
    GH["GitHub<br/>Repo, lint, gitleaks"]
    subgraph CN["Control node (Ubuntu)"]
        A["Ansible<br/>site.yml, 7 roles"]
        V["Ansible Vault<br/>Restic password, SSH key"]
        R["Restic repositories<br/>/srv/restic/dev, prod"]
    end
    subgraph VMS["VirtualBox VMs (Ubuntu)"]
        D["dev-server<br/>Changes tested here"]
        P["prod-server<br/>Promoted from dev"]
    end
    GH -->|git pull| A
    V -.->|secrets| A
    A -->|SSH| D
    A -->|SSH| P
    D -->|SFTP backups| R
    P -->|SFTP backups| R
```

## Prerequisites

**Control node**
- Ansible, with the `community.general` and `ansible.posix` collections.
- An SSH key pair at `~/.ssh/ansible-project` (the `.pub` file is installed for the `ansible` service account).
- SSH server running, with `ufw` rules allowing the VM IPs on port 22.

**Backup target (on the control node)**
- A `resticbackup` user with no sudo.
- Repository directories `/srv/restic/dev` and `/srv/restic/prod`, owned by `resticbackup` (mode 0700).
- A dedicated key pair whose public half is in `resticbackup`'s `authorized_keys`.

**Each VM**
- Ubuntu Server with a static IP configured at install, and the OpenSSH server option selected.
- An initial admin user (`labadmin`) created during the install.

## Bootstrap a new VM

Run once on each new VM, as the initial admin user created during the install:

```
sudo groupadd automation
sudo useradd -m -s /bin/bash -G automation ansible
echo '%automation ALL=(ALL) NOPASSWD:ALL' | sudo tee /etc/sudoers.d/service-account-rule
sudo chmod 0440 /etc/sudoers.d/service-account-rule
sudo visudo -cf /etc/sudoers.d/service-account-rule
sudo install -d -m 700 -o ansible -g ansible /home/ansible/.ssh
echo '<contents of ~/.ssh/ansible-project.pub>' | sudo tee /home/ansible/.ssh/authorized_keys
sudo chown ansible:ansible /home/ansible/.ssh/authorized_keys
sudo chmod 600 /home/ansible/.ssh/authorized_keys
```

Then confirm from the control node: `ssh -i ~/.ssh/ansible-project ansible@<vm-ip>`. The `common` role takes over these settings on the first playbook run.

## Usage

1. Copy `inventory/dev.example.yml` to `inventory/dev.yml` (and the prod example to `prod.yml`) and fill in the real addresses. These files are gitignored.
2. Create `.vault_pass` in the repo root with your vault password (also gitignored).
3. Bootstrap the VM (see above).
4. Run the playbook:
   ```
   ansible-playbook site.yml
   ```
   For prod, add `-i inventory/prod.yml`.

SSH hardening limits login to the `automation` group, so the initial admin user can no longer connect over SSH after the first run.

## Secrets

`inventory/group_vars/all.yml` contains two Vault-encrypted values: `vault_restic_pw` and `vault_restic_ssh_key`. They are encrypted with the author's vault password. To use this repo, replace them with your own:

```
ansible-vault encrypt_string 'your-restic-password' --name vault_restic_pw
ansible-vault encrypt_string --stdin-name vault_restic_ssh_key < ~/.ssh/restic-backup
```

## Roles

| Role | What it does | Status |
|---|---|---|
| `common` | Ansible service account (key-only, sudo) and a non-privileged user, base packages, timezone and NTP, hostname | :white_check_mark: |
| `ssh_hardening` | Key-only login, root login disabled, access limited to the `automation` group with `AllowGroups`, pre-login banner and post-login message | :white_check_mark: |
| `firewall` | `ufw` default-deny inbound; allows SSH from the control node only | :white_check_mark: |
| `patching` | Unattended security updates on Ubuntu's default daily schedule, with an automatic reboot only when one is required, at 23:00 | :white_check_mark: |
| `logging` | Persistent journald with size and age limits; logrotate rules for the `ufw` and `unattended-upgrades` logs | :white_check_mark: |
| `monitoring` | Netdata installed with the official kickstart script and run as a systemd service; CPU alert (warning above 75%, critical above 90%, 5-minute average); dashboard on port 19999 allowed from the control node only | :white_check_mark: |
| `backups` | restic backups of `/var/log` to the control node over SFTP, with daily/weekly/monthly retention, run by a systemd timer; password and key stored in Ansible Vault | :white_check_mark: |

## CI

Pull requests and pushes to `develop` and `master` run `yamllint`, `ansible-lint`, and `gitleaks`. The `lint` and `gitleaks` checks must pass before anything is merged into `master`. Work moves from feature branches into `develop`, and releases are merged into `master` and tagged (see Releases).

## Validation

| Test | Result |
|---|---|
| Idempotency: second run of `site.yml` | `changed=0` on both `dev` and `prod` |
| Restore test: restore a deleted directory from restic | Passed: deleted `/var/log/restore-test`, restored it from snapshot `c6d7fb94`, and the file contents matched the original |
| Alert test: CPU load triggers the Netdata `ops_cpu_usage` alert | Passed (screenshot below) |

![Netdata ops_cpu_usage alert firing](docs/images/netdata-cpu-alert.png)

Restore test output:

```
$ sudo RESTIC_REPOSITORY=sftp:resticbackup@<control-node>:/srv/restic/dev RESTIC_PASSWORD_FILE=/root/.restic-password restic restore latest --target / --include /var/log/restore-test
repository c39b699a opened (version 2, compression level auto)
[0:00] 100.00%  1 / 1 index files loaded
restoring snapshot c6d7fb94 of [/var/log] at 2026-12-24 22:44:01.668369408 -0500 EST by root@dev-server to /
Summary: Restored 4 / 2 files/dirs (45 B / 45 B) in 0:00

$ cat /var/log/restore-test/test.txt
restore test Thu Dec 24 10:43:49 PM EST 2026
```
