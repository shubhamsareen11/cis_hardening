#!/bin/bash

# --- PART 1: Start OpenObserve ---

echo "This script will start the OpenObserve container."

# Prompt for admin credentials
echo "Please enter the initial Admin Email for OpenObserve:"
read -r ADMIN_EMAIL

echo "Please enter the initial Admin Password:"
read -s ADMIN_PASSWORD

# Create the data directory in a consistent location
mkdir -p "$HOME/openobserve/data"
echo "Data directory created at $HOME/openobserve/data"

# Start the container using an absolute path for the data volume
sudo docker run -d --name openobserve \
-v "$HOME/openobserve/data:/data" \
-e ZO_DATA_DIR="/data" \
-e ZO_ROOT_USER_EMAIL="$ADMIN_EMAIL" \
-e ZO_ROOT_USER_PASSWORD="$ADMIN_PASSWORD" \
-p 5080:5080 \
public.ecr.aws/zinclabs/openobserve:latest

echo -e "\n---"
echo "✅ OpenObserve container is starting."
echo "Next, please do the following:"
echo "1. Wait a minute for the service to initialize."
echo "2. Open your browser and navigate to http://<YOUR_SERVER_IP>:5080"
echo "3. Log in with the credentials you just provided."
echo "4. Go to the 'Data Sources' page, select 'Linux', and copy the ingestion token."
echo "5. Run the second script (install_collector.sh) to install the log agent."