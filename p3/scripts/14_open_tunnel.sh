#!/usr/bin/bash

sudo -v

sudo fuser -k 8443/tcp || true

sleep 5

sudo nohup kubectl port-forward svc/argocd-server -n argocd 8443:443 2>&1 >argo_cd_port_forward &

sleep 5

sudo cat argo_cd_port_forward
sudo rm argo_cd_port_forward

sudo ss -tulpn | grep ":8443"
