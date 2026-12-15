#!/usr/bin/bash

sudo apt remove $(dpkg --get-selections docker.io docker-compose \
	docker-doc docker-buildx podman-docker containerd runc | cut -f1)

# Add Docker's official GPG key:
if [ ! -f /etc/apt/keyrings/docker.asc ]; then
	sudo apt update
	sudo apt install ca-certificates curl
	sudo install -m 0755 -d /etc/apt/keyrings
	sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
	sudo chmod a+r /etc/apt/keyrings/docker.asc
fi

# Add the repository to Apt sources:
if [ ! -f /etc/apt/sources.list.d/docker.sources ]; then
	sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types:deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architecture: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
fi

sudo apt update

sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

sudo systemctl status docker
sudo systemctl start docker
