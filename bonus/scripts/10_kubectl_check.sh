#!/usr/bin/bash

echo "Contexte==============="
sudo kubectl config get-contexts
sudo kubectl config use-context k3d-dev-cluster
sudo kubectl config current-context

echo "Acces à l'API========="
sudo kubectl cluster-info
sudo kubectl version

echo "Noeuds==============="
sudo kubectl get nodes -o wide

echo "Namespaces=========="
sudo kubectl get namespaces

echo "Pods systemes======="
sudo kubectl get pods -n kube-system
sudo kubectl wait --for=condition=Available deployment --all -n kube-system --timeout=300s
