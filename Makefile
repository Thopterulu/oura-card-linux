# Makefile for Oura SmartCard Plugin (Linux)
# Distro-agnostic installation for updating Oura/Calypso travel cards

.PHONY: help check setup install uninstall clean test

# Default target
help:
	@echo "============================================================"
	@echo "Oura SmartCard Plugin for Linux"
	@echo "============================================================"
	@echo ""
	@echo "Available targets:"
	@echo "  make check      - Check system dependencies"
	@echo "  make setup      - Extract JAR from official MSI installer"
	@echo "  make install    - Install browser protocol handler"
	@echo "  make uninstall  - Remove protocol handler"
	@echo "  make test       - Test card reader connection"
	@echo "  make clean      - Remove generated files and logs"
	@echo "  make help       - Show this help message"
	@echo ""
	@echo "Quick start:"
	@echo "  1. make check"
	@echo "  2. Install any missing dependencies"
	@echo "  3. make setup"
	@echo "  4. make install"
	@echo ""

# Check all dependencies
check:
	@echo "Checking system dependencies..."
	@./check-deps.sh

# Extract JAR from MSI installer
setup:
	@echo "Starting JAR extraction..."
	@./setup-jar.sh

# Install protocol handler for browser integration
install:
	@if [ ! -f oura-smartcard.jar ]; then \
		echo "ERROR: JAR file not found. Run 'make setup' first."; \
		exit 1; \
	fi
	@echo "Installing browser protocol handler..."
	@./install-handler.sh

# Uninstall protocol handler
uninstall:
	@echo "Removing browser protocol handler..."
	@XDG_DATA_HOME="$${XDG_DATA_HOME:-$$HOME/.local/share}"; \
	DESKTOP_FILE="$$XDG_DATA_HOME/applications/xscp-smartcard.desktop"; \
	if [ -f "$$DESKTOP_FILE" ]; then \
		rm -f "$$DESKTOP_FILE"; \
		echo "Removed: $$DESKTOP_FILE"; \
		if command -v update-desktop-database >/dev/null 2>&1; then \
			update-desktop-database "$$XDG_DATA_HOME/applications" 2>/dev/null || true; \
		fi; \
		if command -v xdg-mime >/dev/null 2>&1; then \
			xdg-mime default '' x-scheme-handler/xscpsmartcard 2>/dev/null || true; \
			xdg-mime default '' x-scheme-handler/smartcard 2>/dev/null || true; \
		fi; \
		echo "Protocol handler uninstalled."; \
		echo "Restart your browser for changes to take effect."; \
	else \
		echo "Protocol handler not found (already uninstalled)."; \
	fi

# Test card reader
test:
	@echo "Testing card reader connection..."
	@if ! command -v pcsc_scan >/dev/null 2>&1; then \
		echo "ERROR: pcsc_scan not found"; \
		echo "Install: apt install pcsc-tools (Ubuntu/Debian)"; \
		exit 1; \
	fi
	@echo "Starting pcsc_scan (Press Ctrl+C to exit)..."
	@echo "Insert your card into the reader to see it detected."
	@echo ""
	@pcsc_scan

# Clean generated files and logs
clean:
	@echo "Cleaning generated files..."
	@rm -f *.log *.log.*
	@rm -f xscp-debug.log traces*.txt
	@echo "Logs cleaned."
	@echo ""
	@echo "Note: JAR file (oura-smartcard.jar) was NOT removed."
	@echo "To remove JAR: rm oura-smartcard.jar"

# Full clean (including JAR)
clean-all: clean
	@echo "Removing JAR file..."
	@rm -f oura-smartcard.jar
	@echo "Full cleanup complete."
