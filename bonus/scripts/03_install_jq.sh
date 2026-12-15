#!/usr/bin/bash

# jq : utilise par 24_create_gitlab_token.sh et 25_create_gitlab_project.sh
command -v jq >/dev/null && { jq --version; exit 0; }

sudo apt-get update
sudo apt-get install -y jq

jq --version
