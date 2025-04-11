#!/usr/bin/env bash
# Copyright (c) 2021-2025 community-scripts ORG
# Author: UK-Jimbo
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE

function header_info {
    clear
    cat <<"EOF"
    _   __                _____           _       __
   / | / /__ _      __   / ___/__________(_)___  / /_
  /  |/ / _ \ | /| / /   \__ \/ ___/ ___/ / __ \/ __/
 / /|  /  __/ |/ |/ /   ___/ / /__/ /  / / /_/ / /_
/_/ |_/\___/|__/|__/   /____/\___/_/  /_/ .___/\__/
                                       /_/
EOF
}

# Color variables
YW="\033[33m"
GN="\033[1;92m"
RD="\033[01;31m"
BL="\033[36m"
CL="\033[m"

# Function to check Proxmox VE version
function pve_check() {
    if ! pveversion | grep -Eq "pve-manager/8\.[1-4](\.[0-9]+)*"; then
        msg_error "This version of Proxmox Virtual Environment is not supported"
        echo -e "Requires Proxmox Virtual Environment Version 8.1 or later."
        echo -e "Exiting..."
        sleep 2
        exit
    fi
}

header_info
pve_check

# Check if git is installed
if ! command -v git >/dev/null 2>&1; then
    echo -e "${RD}Error: Git is not installed. Please install git before proceeding.${CL}"
    exit 1
fi

# Function to verify if repository is from user's fork
verify_fork() {
    local git_username="$1"
    if [ -d ".git" ]; then
        remote_url=$(git remote get-url origin)
        if [[ "$remote_url" != *"$git_username/ProxmoxVED"* ]]; then
            echo -e "${RD}Error: Repository is not from your fork.${CL}"
            echo -e "${YW}Please ensure you're using your forked repository (https://github.com/$git_username/ProxmoxVED)${CL}"
            return 1
        fi
    fi
    return 0
}

# Function to check if we're in ProxmoxVED directory or if it exists in current directory
check_proxmox_ved() {
    if [ "$(basename "$PWD")" = "ProxmoxVED" ]; then
        # Verify if it's user's fork
        git_username=$(git config --global user.name)
        if ! verify_fork "$git_username"; then
            exit 1
        fi
        return 0
    elif [ -d "./ProxmoxVED" ]; then
        cd ProxmoxVED || exit 1
        # Verify if it's user's fork
        git_username=$(git config --global user.name)
        if ! verify_fork "$git_username"; then
            exit 1
        fi
        return 0
    fi
    return 1
}

# Check for ProxmoxVED directory
if ! check_proxmox_ved; then
    echo -e "${YW}ProxmoxVED directory not found in current location.${CL}"
    echo -e "${BL}Would you like to clone the ProxmoxVED repository here? (y/N)${CL}"
    read -r response

    if [[ "$response" =~ ^[Yy]$ ]]; then
        # Get git username
        git_username=$(git config --global user.name)
        if [ -z "$git_username" ]; then
            echo -e "${RD}Error: Git username not configured. Please configure with 'git config --global user.name YOUR_USERNAME'${CL}"
            exit 1
        fi

        echo -e "${GN}Cloning ProxmoxVED repository using configured git username: ${BL}$git_username${CL}"
        if git clone "https://github.com/$git_username/ProxmoxVED.git"; then
            echo -e "${GN}Repository cloned successfully!${CL}"
            cd ProxmoxVED || exit 1
        else
            echo -e "${RD}Failed to clone repository.${CL}"
            exit 1
        fi
    else
        echo -e "${RD}Operation cancelled.${CL}"
        exit 1
    fi
fi
