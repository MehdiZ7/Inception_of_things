#!/usr/bin/bash
set -e
DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO_DIR="$HOME/gitlab-repos/lmilando-iot-conf"
REPO_URL="http://gitlab.localhost:8888/root/lmilando-iot-conf.git"

if [ ! -d "$REPO_DIR/.git" ]; then
  mkdir -p "$(dirname "$REPO_DIR")"
  git clone "$REPO_URL" "$REPO_DIR"
fi
cd "$REPO_DIR"
git branch -M main

if ! git rev-parse --verify -q HEAD >/dev/null; then
  cp -r "$DIR/confs/repo/." .
  git add .
  git commit -m "Initial GitOps structure: playground manifests and Argo CD Application"
fi

git -c credential.helper= \
    -c credential.helper='!f() { echo username=root; echo "password=$(cat ~/.gitlab-lab-token)"; }; f' \
    push -u origin main
git ls-remote origin

