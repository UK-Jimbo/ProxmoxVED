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

function msg_info() {
    local msg="$1"
    echo -e "${YW}[INFO]${CL} ${msg}"
}

function msg_ok() {
    local msg="$1"
    echo -e "${GN}[OK]${CL} ${msg}"
}

function msg_error() {
    local msg="$1"
    echo -e "${RD}[ERROR]${CL} ${msg}"
}

# Function to get user input via whiptail
function get_user_input() {
    # Get author name with git username as default
    git_username=$(git config --global user.name)
    author_name=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter author name" 8 60 "$git_username" \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    # Get source URL
    source_url=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter source website URL" 8 60 \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    # Get default resource values
    cpu_cores=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter default CPU cores" 8 60 "2" \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    ram_size=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter default RAM size in MB" 8 60 "2048" \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    disk_size=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter default disk size in GB" 8 60 "8" \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi
}

# Function to get app configuration via whiptail
function get_app_config() {
    # Get tags
    tags=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --inputbox "Enter tags (max 2, separated by semicolon, no spaces)\nExample: database or adblock;dhcp" 10 60 \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    # Select OS using radiolist
    os=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --radiolist "Choose the default OS" 12 60 3 \
        "debian" "Most Stable & Compatible" ON \
        "ubuntu" "Regular Release Cycle & Updates" OFF \
        "alpine" "Extremely Lightweight" OFF \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    # Get OS version based on selection using radiolist
    case $os in
    "debian")
        version=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
            --radiolist "Choose Debian Version" 10 60 2 \
            "12" "Bookworm (Stable)" ON \
            "11" "Bullseye (Old Stable)" OFF \
            --title "$app_name" 3>&1 1>&2 2>&3)
        ;;
    "ubuntu")
        version=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
            --radiolist "Choose Ubuntu Version" 12 60 3 \
            "24.04" "Noble Numbat (LTS)" ON \
            "22.04" "Jammy Jellyfish (LTS)" OFF \
            "24.10" "Oracular Oriole" OFF \
            --title "$app_name" 3>&1 1>&2 2>&3)
        ;;
    "alpine")
        version=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
            --radiolist "Choose Alpine Version" 10 60 2 \
            "3.19" "Latest Stable" ON \
            "3.18" "Previous Stable" OFF \
            --title "$app_name" 3>&1 1>&2 2>&3)
        ;;
    esac
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi

    # Select container privilege level using radiolist
    privilege_choice=$(whiptail --backtitle "Proxmox VE Helper Scripts - $app_name" \
        --radiolist "\nSelect Container Privilege Level" 12 60 2 \
        "1" "Unprivileged (Recommended for most cases)" ON \
        "0" "Privileged with Hardware Access" OFF \
        --title "$app_name" 3>&1 1>&2 2>&3)
    exitstatus=$?
    if [ $exitstatus != 0 ]; then
        echo -e "${RD}User canceled operation${CL}"
        exit 1
    fi
    unprivileged="$privilege_choice"
}

# Function to update template files
function update_template_files() {
    local app_name="$1"
    local author_name="$2"
    local source_url="$3"
    local cpu_cores="$4"
    local ram_size="$5"
    local disk_size="$6"

    for file in "ct/${app_name}.sh" "install/${app_name}-install.sh" "frontend/public/json/${app_name}.json"; do
        if [ -f "$file" ]; then
            msg_info "Updating $file"

            # Update author name and source URL
            sed -i "s/Author: \[YourUserName\]/Author: ${author_name}/" "$file"
            sed -i "s|Source: \[SOURCE_URL\]|Source: ${source_url}|" "$file"

            # Update CT script specific values
            if [[ "$file" == "ct/${app_name}.sh" ]]; then
                sed -i "s/APP=\"\[APP_NAME\]\"/APP=\"${app_name}\"/" "$file"
                sed -i "s/var_tags=\"\[TAGS\]\"/var_tags=\"${tags}\"/" "$file"
                sed -i "s/var_cpu=\"\[CPU\]\"/var_cpu=\"${cpu_cores}\"/" "$file"
                sed -i "s/var_ram=\"\[RAM\]\"/var_ram=\"${ram_size}\"/" "$file"
                sed -i "s/var_disk=\"\[DISK\]\"/var_disk=\"${disk_size}\"/" "$file"
                sed -i "s/var_os=\"\[OS\]\"/var_os=\"${os}\"/" "$file"
                sed -i "s/var_version=\"\[VERSION\]\"/var_version=\"${version}\"/" "$file"
                sed -i "s/var_unprivileged=\"\[UNPRIVILEGED\]\"/var_unprivileged=\"${unprivileged}\"/" "$file"
            # Update JSON file with collected information
            elif [[ "$file" == "frontend/public/json/${app_name}.json" ]]; then
                # Convert unprivileged value to privileged boolean
                local is_privileged="false"
                if [ "$unprivileged" = "0" ]; then
                    is_privileged="true"
                fi

                # Update JSON values using sed
                sed -i "s/\"name\": \".*\"/\"name\": \"${app_name}\"/" "$file"
                sed -i "s/\"slug\": \".*\"/\"slug\": \"${app_name_lower}\"/" "$file"
                sed -i "s/\"script\": \".*\"/\"script\": \"ct\/${app_name_lower}.sh\"/" "$file"
                sed -i "s/\"privileged\": .*/\"privileged\": ${is_privileged},/" "$file"
                sed -i "s|\"website\": \".*\"|\"website\": \"${source_url}\"|" "$file"
                sed -i "s/\"cpu\": .*/\"cpu\": ${cpu_cores},/" "$file"
                sed -i "s/\"ram\": .*/\"ram\": ${ram_size},/" "$file"
                sed -i "s/\"hdd\": .*/\"hdd\": ${disk_size},/" "$file"
                sed -i "s/\"os\": \".*\"/\"os\": \"${os}\"/" "$file"
                sed -i "s/\"version\": \".*\"/\"version\": \"${version}\"/" "$file"
                sed -i "s/\"date_created\": \".*\"/\"date_created\": \"$(date +%Y-%m-%d)\"/" "$file"
            fi
        fi
    done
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

# After copying template files
msg_info "Getting user input for template values"
get_user_input
get_app_config

# Update the template files with user input
msg_info "Updating template files with provided values"
update_template_files "$app_name_lower" "$author_name" "$source_url" "$cpu_cores" "$ram_size" "$disk_size"

msg_ok "Template files have been updated with your values"
msg_info "Some JSON fields need to be entered manually"
msg_info "Alternatively use the JSON editor at https://community-scripts.github.io/ProxmoxVE/json-editor"

echo -e "${GN}New app files have been created successfully!${CL}"
