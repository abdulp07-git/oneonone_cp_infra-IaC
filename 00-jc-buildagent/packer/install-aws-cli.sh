#!/bin/bash
set -euo pipefail

# --- Configuration ---
# AWS CLI v2 Installation Script
# Latest versions and checksums can be found at:
# https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html

INSTALL_PATH="/usr/local/bin" # Default installation directory. Requires sudo.
                              # For user-specific install without sudo:
                              # INSTALL_PATH="$HOME/.local/bin" or "$HOME/bin"
                              # Ensure this path is in your user's PATH environment variable.

# --- Script Start ---
set -e # Exit immediately if a command exits with a non-zero status

echo "--- AWS CLI v2 Installation Script ---"
echo "Installation Path: $INSTALL_PATH"

# 1. Detect OS and Architecture
OS_TYPE=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH_TYPE=$(uname -m)

case "$OS_TYPE" in
    linux)
        AWS_OS="linux"
        ;;
    darwin)
        AWS_OS="macos"
        ;;
    *)
        echo "Error: Unsupported OS type: $OS_TYPE. This script supports Linux and macOS."
        exit 1
        ;;
esac

case "$ARCH_TYPE" in
    x86_64)
        AWS_ARCH="x86_64"
        ;;
    aarch64|arm64) # For ARM-based systems (e.g., AWS Graviton, Apple M1/M2/M3)
        AWS_ARCH="aarch64"
        ;;
    *)
        echo "Error: Unsupported architecture: $ARCH_TYPE. This script supports x86_64 and aarch64/arm64."
        exit 1
        ;;
esac

echo "Detected OS: $OS_TYPE ($AWS_OS), Architecture: $ARCH_TYPE ($AWS_ARCH)"

# 2. Set download URLs based on OS and architecture
if [ "$AWS_OS" = "linux" ]; then
    if [ "$AWS_ARCH" = "x86_64" ]; then
        AWS_CLI_URL="https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip"
        AWS_CLI_SHA256_URL="https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip.sha256"
        AWS_CLI_SIG_URL="https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip.sig"
    else
        AWS_CLI_URL="https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip"
        AWS_CLI_SHA256_URL="https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip.sha256"
        AWS_CLI_SIG_URL="https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip.sig"
    fi
    AWS_CLI_ZIP="awscliv2.zip"
elif [ "$AWS_OS" = "macos" ]; then
    # macOS uses a universal package that works on both Intel and Apple Silicon
    AWS_CLI_URL="https://awscli.amazonaws.com/AWSCLIV2.pkg"
    AWS_CLI_PKG="AWSCLIV2.pkg"
    echo "Note: macOS installation requires a different approach using the .pkg installer."
    echo "This script will download the installer, but you may need to run it interactively."
fi

# 3. Create a temporary directory for downloads
TEMP_DIR=$(mktemp -d)
if [ ! -d "$TEMP_DIR" ]; then
    echo "Error: Failed to create temporary directory."
    exit 1
fi
echo "Using temporary directory: $TEMP_DIR"

# Function to clean up on exit
cleanup() {
    echo "Cleaning up temporary files..."
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

# 4. Linux Installation
if [ "$AWS_OS" = "linux" ]; then
    # Download AWS CLI zip and SHA256 file
    echo "Downloading AWS CLI from: $AWS_CLI_URL"
    curl -sSL -o "${TEMP_DIR}/${AWS_CLI_ZIP}" "$AWS_CLI_URL" || { echo "Error: Failed to download AWS CLI zip."; exit 1; }
    
    echo "Downloading SHA256 checksum from: $AWS_CLI_SHA256_URL"
    curl -sSL -o "${TEMP_DIR}/${AWS_CLI_ZIP}.sha256" "$AWS_CLI_SHA256_URL" || { echo "Error: Failed to download SHA256 file."; exit 1; }
    
    # Verify checksum for integrity and security
    echo "Verifying checksum..."
    pushd "$TEMP_DIR" > /dev/null
    
    # Extract the expected checksum from the .sha256 file
    EXPECTED_SHA256=$(cat "${AWS_CLI_ZIP}.sha256" | cut -d' ' -f1)
    
    # Calculate the actual checksum of the downloaded file
    if command -v sha256sum &> /dev/null; then
        ACTUAL_SHA256=$(sha256sum "${AWS_CLI_ZIP}" | cut -d' ' -f1)
    elif command -v shasum &> /dev/null; then
        ACTUAL_SHA256=$(shasum -a 256 "${AWS_CLI_ZIP}" | cut -d' ' -f1)
    else
        echo "Error: Neither sha256sum nor shasum found. Cannot verify checksum."
        popd > /dev/null
        exit 1
    fi
    
    if [ "$EXPECTED_SHA256" != "$ACTUAL_SHA256" ]; then
        echo "Error: Checksum verification failed for $AWS_CLI_ZIP."
        echo "Expected: $EXPECTED_SHA256"
        echo "Actual:   $ACTUAL_SHA256"
        echo "The downloaded file might be corrupted or tampered with."
        popd > /dev/null
        exit 1
    fi
    popd > /dev/null
    echo "Checksum verified successfully."
    
    # Unzip AWS CLI installer
    echo "Unzipping AWS CLI to $TEMP_DIR..."
    unzip -q "${TEMP_DIR}/${AWS_CLI_ZIP}" -d "$TEMP_DIR" || { echo "Error: Failed to unzip AWS CLI."; exit 1; }
    
    # Run the installer
    echo "Installing AWS CLI..."
    
    # Check if aws is already installed and get its location
    EXISTING_AWS_PATH=""
    if command -v aws &> /dev/null; then
        EXISTING_AWS_PATH=$(which aws)
        echo "Found existing AWS CLI at: $EXISTING_AWS_PATH"
        echo "Will update the existing installation."
        
        # For update, we need to specify the install and bin directories
        if [ -L "$EXISTING_AWS_PATH" ]; then
            # It's a symlink, get the directory containing it
            EXISTING_BIN_DIR=$(dirname "$EXISTING_AWS_PATH")
            # The actual installation is usually in a parallel directory
            if [ "$EXISTING_BIN_DIR" = "/usr/local/bin" ]; then
                EXISTING_INSTALL_DIR="/usr/local/aws-cli"
            else
                EXISTING_INSTALL_DIR=$(dirname "$EXISTING_BIN_DIR")/aws-cli
            fi
            sudo "${TEMP_DIR}/aws/install" --update --install-dir "$EXISTING_INSTALL_DIR" --bin-dir "$EXISTING_BIN_DIR" || { echo "Error: Failed to update AWS CLI."; exit 1; }
        else
            # Fresh install with update flag just in case
            sudo "${TEMP_DIR}/aws/install" --update --install-dir "/usr/local/aws-cli" --bin-dir "$INSTALL_PATH" || { echo "Error: Failed to install AWS CLI."; exit 1; }
        fi
    else
        # Fresh installation
        sudo "${TEMP_DIR}/aws/install" --install-dir "/usr/local/aws-cli" --bin-dir "$INSTALL_PATH" || { echo "Error: Failed to install AWS CLI."; exit 1; }
    fi
    
    echo "AWS CLI installed successfully."

# 5. macOS Installation
elif [ "$AWS_OS" = "macos" ]; then
    echo "Downloading AWS CLI installer from: $AWS_CLI_URL"
    curl -sSL -o "${TEMP_DIR}/${AWS_CLI_PKG}" "$AWS_CLI_URL" || { echo "Error: Failed to download AWS CLI package."; exit 1; }
    
    echo "Installing AWS CLI using the macOS installer..."
    echo "Note: This may require administrator privileges."
    
    # Check if we're running in a CI/CD environment
    if [ -n "${CI:-}" ] || [ -n "${CONTINUOUS_INTEGRATION:-}" ] || [ -n "${BUILD_ID:-}" ]; then
        # Automated installation for CI/CD
        echo "Detected CI/CD environment. Attempting silent installation..."
        sudo installer -pkg "${TEMP_DIR}/${AWS_CLI_PKG}" -target / || { echo "Error: Failed to install AWS CLI package."; exit 1; }
    else
        # Interactive installation
        echo "Opening installer. Please follow the installation wizard..."
        open "${TEMP_DIR}/${AWS_CLI_PKG}"
        echo ""
        echo "Once the installation is complete, press Enter to continue..."
        read -r
    fi
    
    echo "AWS CLI installation process completed."
fi

# 6. Verify installation
echo "Verifying AWS CLI installation..."
if command -v aws &> /dev/null; then
    echo "AWS CLI installed successfully:"
    aws --version
    echo ""
    echo "Installation location: $(which aws)"
else
    echo "Warning: AWS CLI command not found in PATH after installation."
    echo "Please ensure $INSTALL_PATH is in your system's PATH environment variable."
    echo "You may need to restart your terminal or run: source ~/.bashrc (or ~/.zshrc)"
    exit 1
fi

# 7. Optional: Configure AWS CLI
echo ""
echo "--- AWS CLI v2 Installation Complete ---"
echo ""
echo "Next steps:"
echo "1. Configure AWS credentials by running: aws configure"
echo "2. Or set environment variables:"
echo "   export AWS_ACCESS_KEY_ID=your_access_key"
echo "   export AWS_SECRET_ACCESS_KEY=your_secret_key"
echo "   export AWS_DEFAULT_REGION=your_region"
echo ""
echo "For Azure DevOps pipelines, consider using the AWS Toolkit task or"
echo "configure credentials through secure pipeline variables."