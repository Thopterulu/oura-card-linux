#!/usr/bin/env bash

# Oura SmartCard JAR Setup Script
# Extracts the Java plugin from the official Windows installer

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
JAR_FILE="$SCRIPT_DIR/oura-smartcard.jar"

echo "============================================================"
echo "Oura SmartCard JAR Setup"
echo "============================================================"
echo

# Check if JAR already exists
if [ -f "$JAR_FILE" ]; then
    echo "✓ oura-smartcard.jar already exists"
    echo "  Size: $(du -h "$JAR_FILE" | cut -f1)"
    echo "  Last modified: $(stat -c %y "$JAR_FILE" 2>/dev/null || stat -f %Sm "$JAR_FILE" 2>/dev/null)"
    echo
    read -p "Do you want to re-extract it? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Keeping existing JAR file."
        exit 0
    fi
fi

# Check dependencies
if ! command -v msiextract >/dev/null 2>&1; then
    echo "❌ msiextract not found"
    echo
    echo "Install msitools for your distribution:"
    echo "  Ubuntu/Debian: sudo apt install msitools"
    echo "  Fedora:        sudo dnf install msitools"
    echo "  Arch:          sudo pacman -S msitools"
    echo "  NixOS:         nix-shell -p msitools"
    echo
    exit 1
fi

echo "Step 1: Downloading the official Oura Windows installer"
echo "-----------------------------------------------------"
curl -O "https://storage.googleapis.com/is-cdn-prod/store/file/xscp/V02.01/SetupSmartCardPlugin.msi"
echo
echo "Or download from:"
echo "Visit: https://boutique.oura.com/fr/home"
echo "Look for the Windows plugin download link and put it here:"
echo
read -p "Press Enter once you have downloaded SetupSmartCardPlugin.msi..."
echo

MSI_FILE="$SCRIPT_DIR/SetupSmartCardPlugin.msi"

echo
echo "Step 2: Extracting JAR from MSI installer"
echo "------------------------------------------"

# Create temp directory
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

echo "Extracting MSI contents..."
cd "$TEMP_DIR"
msiextract "$MSI_FILE" >/dev/null 2>&1

# Find the JAR file
EXTRACTED_JAR=$(find . -name "XSCP.jar" -type f | head -1)

if [ -z "$EXTRACTED_JAR" ]; then
    echo "❌ No JAR file found in MSI archive"
    echo
    echo "Expected structure:"
    echo "  SetupSmartCardPlugin.msi"
    echo "    └── Program Files/"
    echo "        └── SmartCardPlugin/"
    echo "            └── XSCP.jar"
    echo
    exit 1
fi

echo "✓ Found JAR: $(basename "$EXTRACTED_JAR")"
echo "  Copying to: $JAR_FILE"
cp "$EXTRACTED_JAR" "$JAR_FILE"
chmod +x "$JAR_FILE"

echo
echo "============================================================"
echo "Setup Complete!"
echo "============================================================"
echo
echo "✓ JAR extracted: oura-smartcard.jar"
echo "  Size: $(du -h "$JAR_FILE" | cut -f1)"
echo
echo "Next steps:"
echo "  1. Verify your card reader: pcsc_scan"
echo "  2. Configure browser protocol handler (see INSTALL.md)"
echo "  3. Test: ./run.sh 'xscpsmartcard://test'"
echo
