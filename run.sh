#!/usr/bin/env bash

# Oura Smart Card Protocol Handler
# Handles xscpsmartcard:// and smartcard:// URLs from the Oura website
# Distro-agnostic launcher for Linux systems

set -e

URL="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/oura-smartcard.log"
JAR_FILE="$SCRIPT_DIR/oura-smartcard.jar"

# Log for debugging
echo "[$(date)] Oura SmartCard Plugin called with: $URL" >> "$LOG_FILE"

# Check if Java is available
if ! command -v java >/dev/null 2>&1; then
    echo "[$(date)] ERROR: Java not found. Please install Java Runtime Environment." >> "$LOG_FILE"
    echo "ERROR: Java not found"
    echo "Install Java for your distribution:"
    echo "  Ubuntu/Debian: sudo apt install default-jre"
    echo "  Fedora:        sudo dnf install java-latest-openjdk"
    echo "  Arch:          sudo pacman -S jre-openjdk"
    exit 1
fi

# Check if JAR exists
if [ ! -f "$JAR_FILE" ]; then
    echo "[$(date)] ERROR: JAR file not found at $JAR_FILE" >> "$LOG_FILE"
    echo "ERROR: oura-smartcard.jar not found"
    echo "Run: make setup"
    exit 1
fi

# Add logging parameter to the URL
URL_WITH_LOG="${URL}&XSCPEnableLog=true&XSCPLogPath=$SCRIPT_DIR/xscp-debug.log"

# Detect PC/SC library location (distro-agnostic)
detect_pcsclite() {
    # Try common library locations across distributions
    local lib_locations=(
        # Ubuntu/Debian x86_64
        /usr/lib/x86_64-linux-gnu/libpcsclite.so.1
        # Ubuntu/Debian ARM64
        /usr/lib/aarch64-linux-gnu/libpcsclite.so.1
        # Ubuntu/Debian ARM32
        /usr/lib/arm-linux-gnueabihf/libpcsclite.so.1
        # Fedora/RHEL/CentOS x86_64
        /usr/lib64/libpcsclite.so.1
        # Arch/Gentoo/Alpine/Generic
        /usr/lib/libpcsclite.so.1
        # OpenSUSE
        /usr/lib64/libpcsclite.so.1
    )

    # Check each location
    for lib_path in "${lib_locations[@]}"; do
        if [ -f "$lib_path" ]; then
            echo "$lib_path"
            return 0
        fi
    done

    # NixOS specific (dynamic path)
    if [ -d /run/current-system/sw ] && command -v nix-store >/dev/null 2>&1; then
        local nix_path=$(nix-store -qR /run/current-system/sw 2>/dev/null | grep "pcsclite.*-lib$" | head -1)
        if [ -n "$nix_path" ] && [ -f "$nix_path/lib/libpcsclite.so.1" ]; then
            echo "$nix_path/lib/libpcsclite.so.1"
            return 0
        fi
    fi

    # Fallback: query system's dynamic linker cache
    if command -v ldconfig >/dev/null 2>&1; then
        local lib_path=$(ldconfig -p 2>/dev/null | grep -m1 'libpcsclite.so.1' | awk '{print $NF}')
        if [ -n "$lib_path" ] && [ -f "$lib_path" ]; then
            echo "$lib_path"
            return 0
        fi
    fi

    return 1
}

PCSCLITE_LIB=$(detect_pcsclite)

# Verify library exists
if [ -z "$PCSCLITE_LIB" ] || [ ! -f "$PCSCLITE_LIB" ]; then
    echo "[$(date)] WARNING: PC/SC library not found automatically" >> "$LOG_FILE"
    echo "[$(date)] Card reader may not be accessible" >> "$LOG_FILE"
    echo "[$(date)] Install pcscd/pcsc-lite package for your distribution" >> "$LOG_FILE"
    PCSCLITE_LIB=""
fi

if [ -n "$PCSCLITE_LIB" ]; then
    echo "[$(date)] Using PC/SC library: $PCSCLITE_LIB" >> "$LOG_FILE"
else
    echo "[$(date)] No PC/SC library specified, using Java defaults" >> "$LOG_FILE"
fi

# Launch the JAR with explicit PC/SC library path if available
if [ -n "$PCSCLITE_LIB" ]; then
    java -Dsun.security.smartcardio.library="$PCSCLITE_LIB" \
         -jar "$JAR_FILE" "$URL_WITH_LOG" >> "$LOG_FILE" 2>&1
else
    java -jar "$JAR_FILE" "$URL_WITH_LOG" >> "$LOG_FILE" 2>&1
fi

EXIT_CODE=$?
echo "[$(date)] Plugin exited with code: $EXIT_CODE" >> "$LOG_FILE"

# Append debug log if it exists
if [ -f "$SCRIPT_DIR/xscp-debug.log" ]; then
    echo "[$(date)] Debug log contents:" >> "$LOG_FILE"
    cat "$SCRIPT_DIR/xscp-debug.log" >> "$LOG_FILE"
fi

exit $EXIT_CODE
