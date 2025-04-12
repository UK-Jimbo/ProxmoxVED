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

# Function to convert string to lowercase
to_lowercase() {
    echo "$1" | tr '[:upper:]' '[:lower:]'
}

# Function to validate and sanitize app name
validate_app_name() {
    local name="$1"
    # Replace spaces with hyphens
    name="${name// /-}"
    # Remove any characters that aren't alphanumeric, hyphens, or underscores
    name=$(echo "$name" | tr -cd '[:alnum:]-_')
    # Remove leading/trailing hyphens or underscores
    name=$(echo "$name" | sed 's/^[-_]*//;s/[-_]*$//')

    if [ -z "$name" ]; then
        return 1
    fi
    echo "$name"
}

# Ask for the new app name
echo -e "${BL}Please enter the name of the new app:${CL}"
read -r app_name
if [ -z "$app_name" ]; then
    echo -e "${RD}Error: App name cannot be empty${CL}"
    exit 1
fi

# Validate and sanitize the app name
app_name=$(validate_app_name "$app_name")
if [ -z "$app_name" ]; then
    echo -e "${RD}Error: Invalid app name. Please use only letters, numbers, hyphens, and underscores${CL}"
    exit 1
fi

# Convert app name to lowercase for filenames
app_name_lower=$(to_lowercase "$app_name")

echo -e "${BL}Using sanitized app name: ${GN}$app_name_lower${CL}"

# Check if files already exist
if [ -f "ct/${app_name_lower}.sh" ] || [ -f "install/${app_name_lower}-install.sh" ] || [ -f "frontend/public/json/${app_name_lower}.json" ]; then
    echo -e "${RD}Error: One or more destination files already exist. Please choose a different app name.${CL}"
    exit 1
fi

# Copy template files
echo -e "${GN}Creating new app files for ${BL}$app_name_lower${CL}"

# Copy CT script
if [ -f "docs/ct/AppName.sh" ]; then
    cp "docs/ct/AppName.sh" "ct/${app_name_lower}.sh"
    echo -e "${GN}Created ct/${app_name_lower}.sh${CL}"
else
    echo -e "${RD}Warning: Template file docs/ct/AppName.sh not found${CL}"
fi

# Copy install script
if [ -f "docs/install/AppName-install.sh" ]; then
    cp "docs/install/AppName-install.sh" "install/${app_name_lower}-install.sh"
    echo -e "${GN}Created install/${app_name_lower}-install.sh${CL}"
else
    echo -e "${RD}Warning: Template file docs/install/AppName-install.sh not found${CL}"
fi

# Copy JSON file
if [ -f "docs/json/AppName.json" ]; then
    cp "docs/json/AppName.json" "frontend/public/json/${app_name_lower}.json"
    echo -e "${GN}Created frontend/public/json/${app_name_lower}.json${CL}"
else
    echo -e "${RD}Warning: Template file docs/json/AppName.json not found${CL}"
fi

echo -e "${GN}New app files have been created successfully!${CL}"
