# Oura Smart Card Reader for Linux

Linux support for updating Oura/Calypso travel cards using smart card readers.

The official Oura website only provides Windows plugins - this project enables Linux users to update their travel cards directly from their system using the official Oura infrastructure.

## Features

- Update Oura cards via the official website on Linux
- Firefox/Chrome browser integration (one-click updates)
- Works with any CCID-compatible smart card reader
- Distro-agnostic: Ubuntu, Debian, Fedora, Arch, NixOS, openSUSE
- Simple Makefile-based installation
- No hardcoded paths or distro-specific hacks

## Quick Start

### 1. Clone Repository

```bash
git clone https://github.com/Thopterulu/oura-card-linux.git
cd oura-linux-card-reader
```

### 2. Check Dependencies

```bash
make check
```

This will tell you what's missing and provide install commands for your distro.

### 3. Install Missing Dependencies

The check will show you exact commands for your distribution, for example:

**Ubuntu/Debian:**
```bash
sudo apt install pcscd libpcsclite1 default-jre msitools pcsc-tools
sudo systemctl enable --now pcscd
```

**Fedora/RHEL:**
```bash
sudo dnf install pcsc-lite java-latest-openjdk msitools pcsc-tools
sudo systemctl enable --now pcscd
```

**Arch Linux:**
```bash
sudo pacman -S pcsclite ccid jre-openjdk msitools
sudo systemctl enable --now pcscd
```

### 4. Extract the Plugin

```bash
make setup
```

This will guide you through downloading and extracting the JAR from the official Windows installer.

### 5. Install Browser Handler

```bash
make install
```

Restart your browser after this step.

### 6. Update Your Card

1. Insert card into reader
2. Visit https://boutique.oura.com/fr/home
3. Click the update button
4. Allow browser to open the link
5. Plugin runs automatically

## Makefile Targets

```bash
make check      # Check system dependencies
make setup      # Extract JAR from MSI installer
make install    # Install browser protocol handler
make uninstall  # Remove protocol handler
make test       # Test card reader (runs pcsc_scan)
make clean      # Remove logs and temporary files
make help       # Show all available targets
```

## Supported Distributions

Tested on:
- NixOS

Should work on any Linux distribution with:
- PC/SC Lite (pcscd)
- Java Runtime Environment (JRE 8+)
- Standard desktop environment (for protocol handlers)

## Hardware Compatibility

- IDBridge CT30 (Gemalto PC Twin Reader)
- Most CCID-compatible smart card readers
- Calypso smart cards (French public transport standard)

## Troubleshooting

### Reader Not Detected

```bash
# Check if pcscd is running
systemctl status pcscd

# Restart it
sudo systemctl restart pcscd

# Test reader
make test
```

### Plugin Connection Fails

```bash
# Check logs
tail -f oura-smartcard.log

# Verify Java
java -version

# Verify PC/SC library
ldconfig -p | grep pcsclite
```

### Browser Doesn't Ask to Open Link

1. Check protocol handler is installed:
   ```bash
   ls ~/.local/share/applications/xscp-smartcard.desktop
   ```

2. Re-run installation:
   ```bash
   make uninstall
   make install
   ```

3. Restart browser completely

## How It Works

1. **Protocol Handler**: Registers `xscpsmartcard://` URL scheme with your browser
2. **Java Plugin**: Extracted from official Windows installer (same code)
3. **PC/SC Communication**: Uses Linux PC/SC daemon to access card reader
4. **Official Servers**: Connects to Oura's servers for key updates
5. **Automatic**: Everything happens when you click "update" on website

## Security & Privacy

- Plugin uses official Oura software (extracted from Windows installer)
- Only connects to official Oura servers (HTTPS/WSS)
- No third-party modifications to plugin code
- Card data encrypted with Calypso standard
- Master keys never leave hardware security modules
- Logs contain card serial (gitignored by default)

## Files

- `Makefile` - Main installation interface
- `run.sh` - Runtime launcher (distro-agnostic)
- `check-deps.sh` - Dependency checker with distro detection
- `setup-jar.sh` - JAR extraction helper
- `install-handler.sh` - Protocol handler installer
- `INSTALL.md` - Detailed installation guide

**Note:** `oura-smartcard.jar` is not included in git. Run `make setup` to extract it from the official installer.

## Contributing

Contributions welcome! Please test on your distribution and report results.

Areas for improvement:
- Additional distribution support
- GUI application
- Automatic MSI download
- Flatpak/Snap packaging

## Legal

This project provides Linux support for official Oura services. It does not:
- Modify card security
- Clone or duplicate cards
- Bypass payment systems
- Violate transport operator policies

The plugin is extracted from the official Windows installer and connects to official Oura servers.

## License

MIT License - see [LICENSE](LICENSE) file.

## Acknowledgments

- Oura/SNCF for the card system
- PC/SC Lite developers
- Calypso protocol community

## Support

- Issues: GitHub Issues
- Discussions: GitHub Discussions
- Installation help: See INSTALL.md

---

**Disclaimer:** This is an unofficial community project. Not affiliated with or endorsed by Oura, SNCF, or any transport operators.
