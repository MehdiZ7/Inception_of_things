#!/usr/bin/bash

sudo kubectl apply -n argocd -f "$HOME/gitlab-repos/lmilando-iot-conf/argocd/applications/playground.yaml"

for i in $(seq 1 60); do
  S=$(sudo kubectl -n argocd get application playground -o jsonpath='{.status.sync.status}/{.status.health.status}')
  echo "$(date +%T) ${S}"
  [ "$S" = "Synced/Healthy" ] && break
  sleep 5
done
sudo kubectl -n dev get deploy,svc,ingress,pods
curl -s http://localhost:8888/; echo

