#!/usr/bin/env bash

# Dependency checker for Oura SmartCard Plugin
# Detects missing dependencies and provides distro-specific install commands

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================================
# Package Database (easy to extend for new distros)
# ============================================================

# Package manager commands
declare -A PKG_INSTALL=(
    ["apt"]="sudo apt install"
    ["dnf"]="sudo dnf install"
    ["pacman"]="sudo pacman -S"
    ["zypper"]="sudo zypper install"
    ["nix"]="nix-env -iA nixpkgs."
)

# Package name mappings: [pkg_manager:dependency]=package_name
declare -A PKG_NAMES=(
    # Java
    ["apt:java"]="default-jre"
    ["dnf:java"]="java-latest-openjdk"
    ["pacman:java"]="jre-openjdk"
    ["zypper:java"]="java-openjdk"
    ["nix:java"]="jre"

    # PC/SC Daemon
    ["apt:pcscd"]="pcscd libpcsclite1"
    ["dnf:pcscd"]="pcsc-lite"
    ["pacman:pcscd"]="pcsclite ccid"
    ["zypper:pcscd"]="pcsc-lite"
    ["nix:pcscd"]="pcsclite"

    # PC/SC Tools
    ["apt:pcsc_scan"]="pcsc-tools"
    ["dnf:pcsc_scan"]="pcsc-tools"
    ["pacman:pcsc_scan"]="ccid"
    ["zypper:pcsc_scan"]="pcsc-tools"
    ["nix:pcsc_scan"]="pcsc-tools"

    # MSI Tools
    ["apt:msiextract"]="msitools"
    ["dnf:msiextract"]="msitools"
    ["pacman:msiextract"]="msitools"
    ["zypper:msiextract"]="msitools"
    ["nix:msiextract"]="msitools"
)

# ============================================================
# Detection Functions
# ============================================================

detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        echo "$ID"
    elif command -v lsb_release >/dev/null 2>&1; then
        lsb_release -si | tr '[:upper:]' '[:lower:]'
    else
        echo "unknown"
    fi
}

detect_package_manager() {
    if command -v apt-get >/dev/null 2>&1; then
        echo "apt"
    elif command -v dnf >/dev/null 2>&1; then
        echo "dnf"
    elif command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    elif command -v zypper >/dev/null 2>&1; then
        echo "zypper"
    elif command -v nix-env >/dev/null 2>&1; then
        echo "nix"
    else
        echo "unknown"
    fi
}

# ============================================================
# Checks
# ============================================================

DISTRO=$(detect_distro)
PKG_MGR=$(detect_package_manager)
INSTALL_CMD="${PKG_INSTALL[$PKG_MGR]:-# Install using your package manager:}"

echo "============================================================"
echo "Oura SmartCard Plugin - Dependency Check"
echo "============================================================"
echo
echo "Detected system: $DISTRO"
echo "Package manager: $PKG_MGR"
echo

MISSING_DEPS=()
MISSING_SERVICES=()

# Check Java
echo -n "Checking for Java Runtime... "
if command -v java >/dev/null 2>&1; then
    JAVA_VERSION=$(java -version 2>&1 | head -n 1 | cut -d'"' -f2)
    echo -e "${GREEN}OK${NC} (version $JAVA_VERSION)"
else
    echo -e "${RED}MISSING${NC}"
    MISSING_DEPS+=("java")
fi

# Check pcscd
echo -n "Checking for PC/SC daemon... "
if command -v pcscd >/dev/null 2>&1; then
    echo -e "${GREEN}OK${NC}"

    # Check if service is running
    echo -n "Checking if pcscd is running... "
    if systemctl is-active --quiet pcscd 2>/dev/null || pgrep -x pcscd >/dev/null 2>&1; then
        echo -e "${GREEN}RUNNING${NC}"
    else
        echo -e "${YELLOW}NOT RUNNING${NC}"
        MISSING_SERVICES+=("pcscd")
    fi
else
    echo -e "${RED}MISSING${NC}"
    MISSING_DEPS+=("pcscd")
fi

# Check pcsc_scan
echo -n "Checking for pcsc_scan... "
if command -v pcsc_scan >/dev/null 2>&1; then
    echo -e "${GREEN}OK${NC}"
else
    echo -e "${YELLOW}OPTIONAL${NC} (useful for testing)"
    MISSING_DEPS+=("pcsc_scan")
fi

# Check msiextract (for setup)
echo -n "Checking for msiextract... "
if command -v msiextract >/dev/null 2>&1; then
    echo -e "${GREEN}OK${NC}"
else
    echo -e "${YELLOW}OPTIONAL${NC} (needed for JAR extraction)"
    MISSING_DEPS+=("msiextract")
fi

# Check for PC/SC library
echo -n "Checking for PC/SC library... "
PCSCLITE_FOUND=false

# Try standard locations first
for lib_path in \
    /usr/lib/x86_64-linux-gnu/libpcsclite.so.1 \
    /usr/lib/aarch64-linux-gnu/libpcsclite.so.1 \
    /usr/lib64/libpcsclite.so.1 \
    /usr/lib/libpcsclite.so.1; do
    if [ -f "$lib_path" ]; then
        echo -e "${GREEN}OK${NC} ($lib_path)"
        PCSCLITE_FOUND=true
        break
    fi
done

# NixOS specific check
if ! $PCSCLITE_FOUND && [ -d /run/current-system/sw ] && command -v nix-store >/dev/null 2>&1; then
    NIX_PATH=$(nix-store -qR /run/current-system/sw 2>/dev/null | grep "pcsclite.*-lib$" | head -1)
    if [ -n "$NIX_PATH" ] && [ -f "$NIX_PATH/lib/libpcsclite.so.1" ]; then
        echo -e "${GREEN}OK${NC} ($NIX_PATH/lib/libpcsclite.so.1)"
        PCSCLITE_FOUND=true
    fi
fi

# Try ldconfig as final fallback
if ! $PCSCLITE_FOUND && command -v ldconfig >/dev/null 2>&1; then
    LIB_PATH=$(ldconfig -p 2>/dev/null | grep libpcsclite.so.1 | awk '{print $NF}' | head -1)
    if [ -n "$LIB_PATH" ] && [ -f "$LIB_PATH" ]; then
        echo -e "${GREEN}OK${NC} ($LIB_PATH)"
        PCSCLITE_FOUND=true
    fi
fi

if ! $PCSCLITE_FOUND; then
    echo -e "${RED}NOT FOUND${NC}"
fi

# Check JAR file
echo -n "Checking for JAR file... "
if [ -f "$(dirname "$0")/oura-smartcard.jar" ]; then
    JAR_SIZE=$(du -h "$(dirname "$0")/oura-smartcard.jar" | cut -f1)
    echo -e "${GREEN}OK${NC} ($JAR_SIZE)"
else
    echo -e "${YELLOW}NOT FOUND${NC} (run 'make setup' to extract)"
fi

echo
echo "============================================================"

# ============================================================
# Summary & Install Instructions
# ============================================================

if [ ${#MISSING_DEPS[@]} -eq 0 ] && [ ${#MISSING_SERVICES[@]} -eq 0 ]; then
    echo -e "${GREEN}All dependencies satisfied!${NC}"
    echo
    echo "Next steps:"
    if [ ! -f "$(dirname "$0")/oura-smartcard.jar" ]; then
        echo "  1. Run: make setup     (extract JAR from MSI)"
        echo "  2. Run: make install   (setup browser handler)"
    else
        echo "  Run: make install      (setup browser handler)"
    fi
else
    echo -e "${YELLOW}Missing dependencies or services:${NC}"
    echo

    if [ ${#MISSING_DEPS[@]} -gt 0 ]; then
        echo "Install missing packages:"
        for dep in "${MISSING_DEPS[@]}"; do
            PKG="${PKG_NAMES["$PKG_MGR:$dep"]}"
            if [ -n "$PKG" ]; then
                echo "  $INSTALL_CMD $PKG"
            else
                echo "  # $dep (check INSTALL.md for your distro)"
            fi
        done
        echo
    fi

    if [ ${#MISSING_SERVICES[@]} -gt 0 ]; then
        echo "Start required services:"
        for svc in "${MISSING_SERVICES[@]}"; do
            echo "  sudo systemctl enable --now $svc"
        done
        echo
    fi

    echo "After installing, run: make check"
fi

echo "============================================================"

# Exit with error if critical deps missing
CRITICAL_MISSING=false
for dep in "${MISSING_DEPS[@]}"; do
    if [[ "$dep" == "java" || "$dep" == "pcscd" ]]; then
        CRITICAL_MISSING=true
    fi
done

if $CRITICAL_MISSING; then
    exit 1
fi

exit 0
