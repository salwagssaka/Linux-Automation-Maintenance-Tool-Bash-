#!/bin/bash
# ======================================================
# mini_projet.sh
# Outil d’automatisation et maintenance
# ======================================================

set -e  # Arrêt du script en cas d'erreur

# ---------------- COULEURS POUR LE TERMINAL ----------------
RED="\e[1;31m"
GREEN="\e[1;32m"
YELLOW="\e[1;33m"
BLUE="\e[1;34m"
CYAN="\e[1;36m"
RESET="\e[0m"

# ---------------- FONCTION UTILITAIRE ----------------
pause() { read -p "Appuyez sur Entrée pour continuer..."; }

# ---------------- FONCTIONS DE BASE ----------------
# Vérifie si un paquet est installé
check_package() { dpkg -s "$1" &> /dev/null; }

# Installe un ou plusieurs paquets si non déjà installés
install_package() {
    for pkg in "$@"; do
        if check_package "$pkg"; then
            echo -e "${YELLOW}$pkg est déjà installé.${RESET}"
        else
            echo -e "${CYAN}Installation de $pkg...${RESET}"
            sudo apt install -y "$pkg" || echo -e "${RED}Erreur lors de l'installation de $pkg${RESET}"
        fi
    done
}

# Installe un package Python via pip si non déjà présent
install_python_package() {
    local pkg="$1"
    if python3 -c "import $pkg" &> /dev/null; then
        echo -e "${YELLOW}$pkg est déjà installé.${RESET}"
    else
        echo -e "${CYAN}Installation Python de $pkg...${RESET}"
        sudo python3 -m pip install --break-system-packages "$pkg"
    fi
}

# Mise à niveau apt avec gestion des erreurs
apt_upgrade_safe() {
    echo -e "${CYAN}Mise à niveau des paquets...${RESET}"
    if ! sudo apt upgrade -y; then
        echo -e "${RED}Erreur détectée, tentative de réparation...${RESET}"
        sudo apt --fix-broken install -y
        sudo apt upgrade -y
    fi
}

# ---------------- GESTION DES PPA ----------------
# Ajoute un PPA si il n'existe pas
add_ppa() {
    local ppa_name="$1"
    if ! grep -h "^deb .*$ppa_name" /etc/apt/sources.list /etc/apt/sources.list.d/* > /dev/null 2>&1; then
        sudo add-apt-repository -y "$ppa_name" > /dev/null 2>&1
        sudo apt update -qq
    fi
}

# Ajout des PPA par défaut (Neovim et Docker)
add_default_ppas() {
    echo -e "${BLUE}Ajout des PPA par défaut...${RESET}"
    
    # Neovim silencieux
    add_ppa ppa:neovim-ppa/stable

    # Docker officiel
    sudo apt-get remove docker docker-engine docker.io containerd runc -y || true
    sudo apt-get install -y ca-certificates curl gnupg lsb-release > /dev/null
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt update -qq
}

# ---------------- CATÉGORIES D'OUTILS ----------------
declare -A dev_tools_base=( [git]="Gestionnaire de versions" [curl]="Transfert de données via URL" [wget]="Téléchargement de fichiers" [unzip]="Décompression ZIP" [htop]="Moniteur système interactif" [ncdu]="Analyseur d’espace disque" [tree]="Affichage arborescence" [neofetch]="Infos système visuelles" )
declare -A python_tools=( [numpy]="Calcul scientifique" [pandas]="Analyse et manipulation de données" [matplotlib]="Graphiques et visualisations" [scikit-learn]="Machine Learning" [jupyter]="Notebooks interactifs" )
declare -A web_tools=( [nodejs]="Environnement JavaScript" [npm]="Gestionnaire de paquets Node.js" [nginx]="Serveur web" [docker.io]="Conteneurisation" [docker-compose]="Orchestration Docker" )
declare -A prog_tools=( [golang-go]="Langage Go" [rustc]="Compilateur Rust" [cargo]="Gestionnaire de Rust" [openjdk-17-jdk]="Java Development Kit" [maven]="Gestionnaire de projet Java" )
declare -A db_tools=( [postgresql]="Base de données relationnelle" [mysql-server]="Serveur MySQL" )
declare -A devops_tools=( [ansible]="Automatisation serveurs" [kubectl]="Kubernetes CLI" [helm]="Gestion packages Kubernetes" [awscli]="AWS Command Line" )
declare -A security_tools=( [nmap]="Scanner réseau" [wireshark]="Analyseur de paquets réseau" [metasploit-framework]="Tests de pénétration" [sqlmap]="Tests injection SQL" )
declare -A design_tools=( [gimp]="Éditeur graphique" [inkscape]="Illustrations vectorielles" [blender]="Modélisation 3D" [krita]="Peinture numérique" )
declare -A gaming_tools=( [steam]="Plateforme de jeux" [lutris]="Gestionnaire de jeux Linux" [obs-studio]="Streaming et capture vidéo" [vlc]="Lecteur multimédia" [discord]="Communication pour gamers" )
declare -A ide_tools=( [code]="Visual Studio Code" [neovim]="Éditeur avancé" [vim]="Éditeur classique" )
declare -A sys_tools=( [gnome-tweaks]="Personnalisation GNOME" [synaptic]="Gestionnaire de paquets graphique" [bleachbit]="Nettoyage système" [timeshift]="Sauvegarde système" )

# ---------------- FONCTION D'INSTALLATION ----------------
install_category() {
    local category_name="$1"
    shift
    declare -n tools_ref="$1"

    echo -e "${BLUE}=== $category_name ===${RESET}"
    echo "Choisissez les outils à installer (numéros séparés par espace) ou 'all' pour tout :"

    local i=1
    local tool_names=()
    for tool in "${!tools_ref[@]}"; do
        echo "$i. $tool → ${tools_ref[$tool]}"
        tool_names+=("$tool")
        ((i++))
    done
    echo "all. Tout installer"
    echo "0. Retour"

    read -p "Votre choix : " selection
    [[ "$selection" == "0" ]] && return

    local selected_tools=()
    if [[ "$selection" == "all" ]]; then
        selected_tools=("${tool_names[@]}")
    else
        for num in $selection; do
            [[ $num -ge 1 && $num -le ${#tool_names[@]} ]] && selected_tools+=("${tool_names[$((num-1))]}")
        done
    fi

    # Installation des outils sélectionnés
    for tool in "${selected_tools[@]}"; do
        if [[ "$category_name" == "Python & Data Science / IA" ]]; then
            install_package python3 python3-pip python3-venv
            install_python_package "$tool"
        else
            install_package "$tool"
        fi
    done

    pause
}

# ---------------- MENU des outils ----------------
dev_categories() {
    while true; do
        tput reset
        echo -e "${BLUE}=== Menu Catégories de Développement ===${RESET}"
        echo "1. Outils de Base & Productivité"
        echo "2. Développement Web"
        echo "3. Python & Data Science / IA"
        echo "4. Programmation (Rust, Go, Java)"
        echo "5. Bases de Données"
        echo "6. Outils DevOps & Cloud"
        echo "7. Sécurité / Pentest"
        echo "8. Design / Graphisme"
        echo "9. Gaming / Streaming"
        echo "10. Éditeurs & IDE"
        echo "11. Outils Système / Utilitaires"
        echo "12. Retour au menu principal"
        read -p "Choisissez une catégorie (1-12) : " cat_choice

        case $cat_choice in
            1) install_category "Outils de Base & Productivité" dev_tools_base ;;
            2) install_category "Développement Web" web_tools ;;
            3) install_category "Python & Data Science / IA" python_tools ;;
            4) install_category "Programmation (Rust, Go, Java)" prog_tools ;;
            5) install_category "Bases de Données" db_tools ;;
            6) install_category "Outils DevOps & Cloud" devops_tools ;;
            7) install_category "Sécurité / Pentest" security_tools ;;
            8) install_category "Design / Graphisme" design_tools ;;
            9) install_category "Gaming / Streaming" gaming_tools ;;
            10) install_category "Éditeurs & IDE" ide_tools ;;
            11) install_category "Outils Système / Utilitaires" sys_tools ;;
            12) return ;;
            *) echo -e "${RED}Option invalide !${RESET}"; pause ;;
        esac
    done
}

maintenance_menu() {
    while true; do
        tput reset
        echo -e "${BLUE}=== Menu Maintenance Système ===${RESET}"
        echo "1. Mise à jour (apt update)"
        echo "2. Mise à niveau (apt upgrade)"
        echo "3. Supprimer paquets inutiles (autoremove)"
        echo "4. Nettoyage cache (autoclean + clean)"
        echo "5. Retour"
        read -p "Choisissez une option (1-5) : " m_choice

        case $m_choice in
            1) sudo apt update; pause ;;
            2) apt_upgrade_safe; pause ;;
            3) sudo apt autoremove -y; pause ;;
            4) sudo apt autoclean -y; sudo apt clean -y; pause ;;
            5) return ;;
            *) echo -e "${RED}Option invalide !${RESET}"; pause ;;
        esac
    done
}

# ---------------- MENU PRINCIPAL ----------------
main_menu() {
    add_default_ppas
    while true; do
        tput reset
        echo -e "${BLUE}=== Menu Principal - Automatisation et Maintenance ===${RESET}"
        echo "1. Maintenance du système"
        echo "2. Installation automatique des outils"
        echo "3. Quitter"
        read -p "Choisissez une option (1-3) : " option

        case $option in
            1) maintenance_menu ;;
            2) dev_categories ;;
            3) echo -e "${GREEN}Merci d’avoir utilisé l’outil ! ${RESET}"; exit 0 ;;
            *) echo -e "${RED}Option invalide !${RESET}"; pause ;;
        esac
    done
}

# ---------------- LANCEMENT ----------------
main_menu