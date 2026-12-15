#!/usr/bin/bash
set -e
VERSION="${1:?usage: $0 v1|v2}"
cd "$HOME/gitlab-repos/lmilando-iot-conf"

git pull -q
sed -i "s#image: wil42/playground:v[0-9]*#image: wil42/playground:${VERSION}#" manifests/playground/deployment.yaml
if git diff --quiet; then
  echo "Le depot est deja en ${VERSION}"
  exit 0
fi
git diff
git commit -qam "Deploy playground ${VERSION}"
git -c credential.helper= \
    -c credential.helper='!f() { echo username=root; echo "password=$(cat ~/.gitlab-lab-token)"; }; f' \
    push -q origin main
T0=$(date +%s)
echo "$(date +%T) push effectue : a partir d'ici, on ne fait qu'observer"

until [ "$(sudo kubectl -n dev get deploy wil-playground -o jsonpath='{.spec.template.spec.containers[0].image}')" = "wil42/playground:${VERSION}" ]; do
  sleep 2
done
echo "$(date +%T) Argo CD a synchronise le Deployment ($(( $(date +%s) - T0 )) s apres le push)"
sudo kubectl -n dev rollout status deploy/wil-playground --timeout=300s
echo "$(date +%T) rollout termine ($(( $(date +%s) - T0 )) s apres le push)"

for i in $(seq 1 15); do
  R=$(curl -s http://localhost:8888/)
  echo "$R" | grep -q "\"${VERSION}\"" && break
  sleep 2
done
echo "$(date +%T) reponse de l'application : $R"

