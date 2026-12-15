#!/usr/bin/bash

# Premier demarrage 
# On attend que le Pod soit pret 
sudo kubectl -n gitlab wait --for=condition=Ready pod -l app.kubernetes.io/name=gitlab --timeout=1200s
sudo kubectl -n gitlab get pods,pvc,svc,ingress
echo "readiness : $(curl -s http://gitlab.localhost:8888/-/readiness)"
curl -s -o /dev/null -w "page de connexion : HTTP %{http_code}\n" http://gitlab.localhost:8888/users/sign_in

