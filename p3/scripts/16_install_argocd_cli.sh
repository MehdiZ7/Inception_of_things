#!/usr/bin/bash

ARCH=$(dpkg --print-architecture)
ARGOCD_VERSION=$(sudo kubectl -n argocd get deploy argocd-server -o jsonpath='{.spec.template.spec.containers[0].image}' | cut -d: -f2)
echo "Version serveur : ${ARGOCD_VERSION}"

curl -sSL -o /tmp/argocd \
   "https://github.com/argoproj/argo-cd/releases/download/${ARGOCD_VERSION}/argocd-linux-${ARCH}"
sudo install -m 0555 /tmp/argocd /usr/local/bin/argocd
sudo rm /tmp/argocd

argocd version --client --short

ARGOCD_PWD=$(sudo kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
argocd login localhost:8443 --username admin --password "$ARGOCD_PWD" --insecure
unset ARGOCD_PWD
