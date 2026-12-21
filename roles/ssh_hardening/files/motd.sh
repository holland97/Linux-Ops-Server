#!/usr/bin/env bash
# Post-login message, shown after a successful login

CYAN='\033[1;36m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
DIM='\033[2m'
RESET='\033[0m'

printf "\n"
printf "${CYAN}  LINUX-OPS-SERVER${RESET}\n"
printf "${DIM}  ---------------------------------------------${RESET}\n"
printf "  Host:  ${GREEN}$(hostname)${RESET}\n"
printf "  Managed by ${CYAN}Ansible${RESET}\n"
printf "${YELLOW}  Manual changes will be overwritten on the next run.${RESET}\n"
printf "${DIM}  Authorized use only. Activity may be monitored and logged.${RESET}\n"
printf "\n"
