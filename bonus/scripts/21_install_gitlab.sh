#!/usr/bin/bash
set -e
DIR="$(cd "$(dirname "$0")/.." && pwd)"

sudo kubectl create namespace gitlab --dry-run=client -o yaml | sudo kubectl apply -f -

# Creation du mot de passe root
if ! sudo kubectl -n gitlab get secret gitlab-root-password >/dev/null 2>&1; then
  sudo kubectl -n gitlab create secret generic gitlab-root-password \
    --from-literal=root-password="$(openssl rand -base64 24)"
fi

sudo kubectl apply -n gitlab -f "${DIR}/confs/gitlab/"

