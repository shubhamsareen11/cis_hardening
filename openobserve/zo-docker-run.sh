#!/bin/bash

# Prompt the user to enter admin credentials for Openobserve
echo "Please enter Admin Email:"
read -s ADMIN_EMAIL 
export ZO_ROOT_USER_EMAIL="$ADMIN_EMAIL"

echo "Please enter Admin Password:"
read -s ADMIN_PASSWORD 
export ZO_ROOT_USER_PASSWORD="$ADMIN_PASSWORD"

mkdir -p ~/openobserve/data

sudo docker run -d --name openobserve \
-v "$PWD/openobserve/data:/data" \
-e ZO_DATA_DIR="/data" \
-e ZO_ROOT_USER_EMAIL="$ZO_ROOT_USER_EMAIL" \
-e ZO_ROOT_USER_PASSWORD="$ZO_ROOT_USER_PASSWORD" \
-p 5080:5080 \
openobserve/openobserve:latest

# Download the installation script for Openobserve log collector
curl -O https://raw.githubusercontent.com/openobserve/agents/main/linux/install.sh
chmod +x install.sh

# Prompt the user to enter Openobserve token for installing the collector
# This will be availanble from the Openobserve UI once the container is up and running and you are able to login
# http://<SERVER_PUBLIC_IP>:5080/web/ingestion/recommended/linux?org_identifier=default
echo "Please enter Openobserve token:"
read -s OPENOBSERVE_TOKEN 
export ZO_ROOT_USER_TOKEN="$OPENOBSERVE_TOKEN"

# Install the collector
SERVER_PUBLIC_IP=$(curl ifconfig.me)
sudo ./install.sh http://${SERVER_PUBLIC_IP}:5080/api/default/ $ZO_ROOT_USER_TOKEN