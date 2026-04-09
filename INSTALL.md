# Installation Guide - Oura Card Reader for Linux

Complete installation guide for setting up the Oura smart card plugin on Linux.

## Overview

This tool enables you to update Oura/Calypso travel cards on Linux using the official Oura infrastructure. It works on all major Linux distributions.

## Prerequisites

### Hardware
- CCID-compatible smart card reader (e.g., IDBridge CT30)
- Oura/Calypso travel card

### Software
- PC/SC daemon (pcscd)
- Java Runtime Environment (JRE 8+)
- msitools (for JAR extraction)
- Desktop environment (for browser integration)

## Installation Steps

### 1. Clone Repository

```bash
git clone https://github.com/Thopterulu/oura-card-linux.git
cd oura-linux-card-reader
```

### 2. Check Dependencies

Run the dependency checker:

```bash
make check
```

This will:
- Detect your distribution automatically
- Check what's installed
- Show you exactly what to install if anything is missing

### 3. Install Missing Dependencies

The checker provides distro-specific commands. Follow the output from `make check`.

#### Ubuntu/Debian

```bash
sudo apt install pcscd libpcsclite1 pcsc-tools default-jre msitools
sudo systemctl enable --now pcscd
sudo usermod -a -G scard $USER
```

Log out and back in for group membership to take effect.

#### Fedora/RHEL/CentOS

```bash
sudo dnf install pcsc-lite pcsc-tools java-latest-openjdk msitools
sudo systemctl enable --now pcscd
sudo usermod -a -G pcscd $USER
```

#### Arch Linux

```bash
sudo pacman -S pcsclite ccid pcsc-tools jre-openjdk msitools
sudo systemctl enable --now pcscd
sudo usermod -a -G pcscd $USER
```

#### openSUSE

```bash
sudo zypper install pcsc-lite pcsc-tools java-openjdk msitools
sudo systemctl enable --now pcscd
sudo usermod -a -G scard $USER
```

#### NixOS

Add to your configuration:

```nix
# /etc/nixos/configuration.nix
{
  services.pcscd.enable = true;
  hardware.gpgSmartcards.enable = true;

  users.users.YOUR_USERNAME.extraGroups = [ "scard" ];

  environment.systemPackages = with pkgs; [
    pcsc-tools
    pcsclite
    jre
    msitools
  ];
}
```

Then rebuild:
```bash
sudo nixos-rebuild switch
```

### 4. Extract the JAR

The JAR file must be extracted from the official Windows installer:

```bash
make setup
```

This script will:
1. download the official MSI installer
2. Extract the JAR file automatically
3. Verify the extraction

**Note:** The MSI can be downloaded from:
- https://boutique.oura.com/fr/home (look for Windows plugin)
- Direct link: https://storage.googleapis.com/is-cdn-prod/store/file/xscp/V02.01/SetupSmartCardPlugin.msi

### 5. Test Card Reader (Optional)

Verify your card reader is working:

```bash
make test
```

This runs `pcsc_scan`. You should see your reader detected. Insert your card to verify it's recognized.

Press Ctrl+C to exit.

### 6. Install Browser Handler

Register the protocol handler with your browser:

```bash
make install
```

This will:
- Create desktop entry for protocol handler
- Register `xscpsmartcard://` and `smartcard://` URL schemes
- Set up XDG MIME associations

**Restart your browser after this step.**

### 7. Verify Installation

Check that everything is set up:

```bash
# Protocol handler installed?
ls ~/.local/share/applications/xscp-smartcard.desktop

# JAR file present?
ls oura-smartcard.jar

# Dependencies OK?
make check
```

## Usage

### Update Your Card

1. Insert your travel card into the reader
2. Open your browser (Firefox, Chrome, etc.)
3. Visit https://boutique.oura.com/fr/home
4. Log in to your account
5. Click the card update button
6. Browser will ask to open the link - click "Allow" or "Open"
7. Plugin runs automatically in the background
8. Wait for completion message on the website

### Check Logs

If something goes wrong, check the logs:

```bash
tail -f oura-smartcard.log
```

## Advanced Configuration

### Manual PC/SC Library Path

The script auto-detects the PC/SC library. If detection fails, you can manually edit `run.sh`:

```bash
# Find your library:
ldconfig -p | grep libpcsclite

# Edit run.sh and set PCSCLITE_LIB directly if needed
```

### NixOS Protocol Handler

For NixOS, you may prefer to manage the protocol handler declaratively in your `home.nix`:

```nix
{
  home.file = {
    ".local/share/applications/xscp-smartcard.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=Oura SmartCard Plugin
      Exec=/path/to/oura-linux-card-reader/run.sh %u
      MimeType=x-scheme-handler/xscpsmartcard;x-scheme-handler/smartcard;
      NoDisplay=true
      Terminal=false
    '';
  };

  xdg.mimeApps.defaultApplications = {
    "x-scheme-handler/xscpsmartcard" = "xscp-smartcard.desktop";
    "x-scheme-handler/smartcard" = "xscp-smartcard.desktop";
  };
}
```

## Troubleshooting

### Reader Not Detected

```bash
# Check USB devices
lsusb | grep -i gemalto

# Check pcscd status
systemctl status pcscd

# Restart pcscd
sudo systemctl restart pcscd

# Check reader
pcsc_scan
```

### Java Errors

```bash
# Check Java version
java -version

# Should be Java 8 or higher
```

### Browser Doesn't Prompt

1. Verify protocol handler is installed:
   ```bash
   xdg-mime query default x-scheme-handler/xscpsmartcard
   ```
   Should output: `xscp-smartcard.desktop`

2. Reinstall handler:
   ```bash
   make uninstall
   make install
   ```

3. Clear browser cache and restart completely

4. Try a different browser (Firefox works best)

### Plugin Connection Fails

1. Check internet connection
2. Verify Oura website is accessible
3. Check firewall isn't blocking Java
4. Review logs: `cat oura-smartcard.log`

### Permission Issues

If you get permission errors accessing the card reader:

```bash
# Check your groups
groups

# Should include 'scard' or 'pcscd'
# If not, add yourself:
sudo usermod -a -G scard $USER

# Log out and back in
```

## Uninstallation

### Remove Protocol Handler

```bash
make uninstall
```

### Remove Everything

```bash
make clean        # Remove logs only
# or
make clean-all    # Remove logs and JAR
```

Then delete the repository directory.

## Distribution-Specific Notes

### Fedora
- SELinux may interfere - check `ausearch -m avc` if issues occur
- Use `sudo setsebool -P allow_execstack on` if needed (not recommended for production)

### Arch Linux
- Use `jre-openjdk` for minimal install or `jdk-openjdk` for full SDK

### NixOS
- Declarative configuration recommended
- Services must be enabled in configuration.nix
- PC/SC library path detection works automatically

### openSUSE
- May need to add user to 'scard' group manually

## Security Considerations

- The JAR file is the official Oura plugin (unmodified)
- Only connects to official Oura servers
- Uses HTTPS/WSS for all communications
- Card data encrypted using Calypso standard
- Logs may contain card serial number (kept local, gitignored)
- No sensitive data transmitted to third parties

## Getting Help

- Check the troubleshooting section above
- Review logs: `cat oura-smartcard.log`
- Run dependency check: `make check`
- Use AI or stackoverflow

## Next Steps

After installation:
1. Keep your card updated regularly
2. Check logs occasionally for errors
3. Report any distribution-specific issues
4. Contribute improvements back to the project

---

For more information, see [README.md](README.md)
