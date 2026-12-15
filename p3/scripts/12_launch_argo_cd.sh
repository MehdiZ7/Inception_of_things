#!/usr/bin/bash

sudo kubectl wait --for=condition=Ready pods --all -n argocd --timeout=600s
sudo kubectl get pods -n argocd -o wide
sudo kubectl get svc -n argocd
