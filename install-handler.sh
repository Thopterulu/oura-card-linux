#!/usr/bin/env bash

# Browser protocol handler installer for Oura SmartCard Plugin
# Registers xscpsmartcard:// and smartcard:// URL schemes

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_PATH="$SCRIPT_DIR/run.sh"

# XDG base directory specification
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
APPLICATIONS_DIR="$XDG_DATA_HOME/applications"
DESKTOP_FILE="$APPLICATIONS_DIR/xscp-smartcard.desktop"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo "============================================================"
echo "Oura SmartCard - Browser Protocol Handler Installation"
echo "============================================================"
echo

# Check if run.sh exists
if [ ! -f "$SCRIPT_PATH" ]; then
    echo "ERROR: run.sh not found at $SCRIPT_PATH"
    exit 1
fi

# Create applications directory if it doesn't exist
if [ ! -d "$APPLICATIONS_DIR" ]; then
    echo "Creating $APPLICATIONS_DIR..."
    mkdir -p "$APPLICATIONS_DIR"
fi

# Create desktop entry
echo "Creating desktop entry..."
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=Oura SmartCard Plugin
Comment=Handler for Oura smart card protocol
Exec=$SCRIPT_PATH %u
MimeType=x-scheme-handler/xscpsmartcard;x-scheme-handler/smartcard;
NoDisplay=true
Terminal=false
Categories=Utility;
StartupNotify=false
EOF

echo -e "${GREEN}OK${NC} Desktop file created: $DESKTOP_FILE"

# Update desktop database
echo "Updating desktop database..."
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APPLICATIONS_DIR" 2>/dev/null || true
    echo -e "${GREEN}OK${NC} Desktop database updated"
else
    echo -e "${YELLOW}WARNING${NC} update-desktop-database not found (optional)"
fi

# Register MIME types
echo "Registering protocol handlers..."

if command -v xdg-mime >/dev/null 2>&1; then
    xdg-mime default xscp-smartcard.desktop x-scheme-handler/xscpsmartcard 2>/dev/null || true
    xdg-mime default xscp-smartcard.desktop x-scheme-handler/smartcard 2>/dev/null || true
    echo -e "${GREEN}OK${NC} Protocol handlers registered"
else
    echo -e "${YELLOW}WARNING${NC} xdg-mime not found, manual registration may be needed"
fi

# NixOS-specific: Create mimeApps.list if needed
if [ -f /etc/NIXOS ]; then
    MIMEAPPS="$XDG_DATA_HOME/applications/mimeapps.list"
    echo "Detected NixOS, updating mimeapps.list..."

    if [ ! -f "$MIMEAPPS" ]; then
        echo "[Default Applications]" > "$MIMEAPPS"
    fi

    # Add handlers if not already present
    if ! grep -q "x-scheme-handler/xscpsmartcard" "$MIMEAPPS" 2>/dev/null; then
        echo "x-scheme-handler/xscpsmartcard=xscp-smartcard.desktop" >> "$MIMEAPPS"
    fi
    if ! grep -q "x-scheme-handler/smartcard" "$MIMEAPPS" 2>/dev/null; then
        echo "x-scheme-handler/smartcard=xscp-smartcard.desktop" >> "$MIMEAPPS"
    fi
fi

echo
echo "============================================================"
echo -e "${GREEN}Installation complete!${NC}"
echo "============================================================"
echo
echo "Protocol handlers registered:"
echo "  - xscpsmartcard://"
echo "  - smartcard://"
echo
echo "Next steps:"
echo "  1. Restart your browser (Firefox, Chrome, etc.)"
echo "  2. Insert your card into the reader"
echo "  3. Visit https://boutique.oura.com/fr/home"
echo "  4. Click the update button"
echo "  5. Allow the browser to open the link"
echo
echo "The plugin will run automatically when you click update."
echo
echo "To check logs: tail -f $SCRIPT_DIR/oura-smartcard.log"
echo "To uninstall: make uninstall"
echo
