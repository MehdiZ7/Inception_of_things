#!/usr/bin/bash
set -e

sudo kubectl create namespace argocd --dry-run=client -o yaml | sudo kubectl apply -f -

RECONCILIATION=45s
sudo kubectl create configmap argocd-cm -n argocd \
   --from-literal=timeout.reconciliation=${RECONCILIATION} \
   --from-literal=timeout.reconciliation.jitter=0s \
   --dry-run=client -o yaml \
   | sudo kubectl apply --server-side --force-conflicts --field-manager=lab-reconciciliation -f -

sudo kubectl apply -n argocd --server-side --force-conflicts \
  -f "https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml"
