#!/usr/bin/bash

kubectl version --client --output=yaml && exit 0

if [ ! -f kubectl ] || [ ! -f kubectl.sha256 ]; then
	curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
	curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl.sha256"
fi
echo "$(cat kubectl.sha256) kubectl" | sha256sum --check | (grep "kubectl: OK" || exit 1)

sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

kubectl version --client --output=yaml
