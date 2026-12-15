#!/usr/bin/bash

# Distribution (ubuntu ou debian) pour choisir le bon depot Docker
. /etc/os-release
case "$ID" in
	ubuntu|debian) DISTRO="$ID" ;;
	*) echo "Distribution non supportee : $ID" >&2; exit 1 ;;
esac

OLD_PKGS=$(dpkg --get-selections docker.io docker-compose \
	docker-doc docker-buildx podman-docker containerd runc 2>/dev/null | cut -f1)
[ -n "$OLD_PKGS" ] && sudo apt-get remove -y $OLD_PKGS

# Add Docker's official GPG key:
if [ ! -f /etc/apt/keyrings/docker.asc ]; then
	sudo apt-get update
	sudo apt-get install -y ca-certificates curl
	sudo install -m 0755 -d /etc/apt/keyrings
	sudo curl -fsSL "https://download.docker.com/linux/${DISTRO}/gpg" -o /etc/apt/keyrings/docker.asc
	sudo chmod a+r /etc/apt/keyrings/docker.asc
fi

# Add the repository to Apt sources:
if [ ! -f /etc/apt/sources.list.d/docker.sources ]; then
	sudo tee /etc/apt/sources.list.d/docker.sources <<EOT
Types: deb
URIs: https://download.docker.com/linux/${DISTRO}
Suites: ${VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOT
fi

sudo apt-get update

sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

sudo systemctl enable --now docker
sudo systemctl --no-pager status docker
