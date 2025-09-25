#!/bin/bash

# --- PART 2: Install Log Collector ---

echo "This script will install the OpenObserve log collector."

# Prompt for the server IP/hostname
# echo "Please enter the public IP address or hostname of your OpenObserve server:"
# read -r OPENOBSERVE_HOST

# For single node implementation, Openobserve is running on the same Ubuntu host where logs need to be ingested from
OPENOBSERVE_HOST="localhost"

# Prompt for the ingestion token
echo "Please enter the OpenObserve ingestion token you copied from the UI:"
read -s OPENOBSERVE_TOKEN

# Download the installation script
if [ ! -f install.sh ]; then
    echo "Downloading collector installation script..."
    curl -O https://raw.githubusercontent.com/openobserve/agents/main/linux/install.sh
    chmod +x install.sh
fi

echo "Running the collector installation..."
# Install the collector using the provided details
sudo ./install.sh "http://${OPENOBSERVE_HOST}:5080/api/default/" "$OPENOBSERVE_TOKEN"

echo "✅ Collector installation complete."