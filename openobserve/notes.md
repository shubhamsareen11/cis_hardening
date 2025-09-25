# Openobserve Setup

## Update your package list and install prerequisites
```bash
sudo apt update
sudo apt install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
```

## Add Docker's official GPG key
```bash
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg
```

## Add the Docker repository to APT sources
```bash
sudo echo "deb [arch="$(dpkg --print-architecture)" signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu "$(. /etc/os-release && echo "$VERSION_CODENAME")" stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
```

## Install Docker Engine, containerd, and Docker Compose
```bash
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

## Verify Docker installation
```bash
sudo docker run hello-world
```

## Manage Docker as a non-root user
```bash
sudo usermod -aG docker $USER
```
Note: Log out and log back in for this change to take effect.

## Run Openobserve
Run the Openobserve installation script and start its docker container
```bash
cd /home/ubuntu
vi zo-docker-run.sh
sudo chmod 700 zo-docker-run.sh
sudo ./zo-docker-run.sh
```

Install the Openobserve OTEL Log Collector
```bash
cd /home/ubuntu
vi zo-install-collector.sh
sudo chmod 700 zo-install-collector.sh
sudo ./zo-install-collector.sh
```

- Check for any any errors you are getting in the `otel-collector` service.
- Change config file ownership for OTEL Log Collector service i.e. `/etc/otel-config.yaml`, to user - `openobserve-agent` and restart the service.
- Add the user `openobserve-agent` to the groups `systemd-journal` and `adm` so that it has access to the `jounald` and `/var/log/**.log` logs
```bash
sudo systemctl status otel-collector.service
sudo journalctl -u otel-collector.service
systemctl show otel-collector.service | grep '^User='
sudo chown openobserve-agent:openobserve-agent /etc/otel-config.yaml
sudo usermod -a -G systemd-journal openobserve-agent
sudo usermod -a -G adm openobserve-agent
sudo systemctl restart otel-collector.service
sudo systemctl status otel-collector.service
```

See the running Openobserve docker container
```
$ docker ps

CONTAINER ID   IMAGE                            COMMAND          CREATED         STATUS         PORTS                                         NAMES
d09ea0076cca   openobserve/openobserve:latest   "/openobserve"   3 minutes ago   Up 3 minutes   0.0.0.0:5080->5080/tcp, [::]:5080->5080/tcp   openobserve
```

Stop and delete the Openobserve docker container
```bash
docker stop openobserve
docker rm openobserve
```