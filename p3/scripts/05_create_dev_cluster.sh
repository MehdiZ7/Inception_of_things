#!/usr/bin/bash

sudo k3d cluster create dev-cluster \
  --image rancher/k3s:v1.37.2-k3s1 \
  --servers 1 \
  --agents 2 \
  --api-port 127.0.0.1:6550 \
  --port "127.0.0.1:8080:80@loadbalancer" \
  --wait
