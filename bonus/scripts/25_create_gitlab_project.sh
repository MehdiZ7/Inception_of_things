#!/usr/bin/bash

GITLAB_TOKEN=$(cat "$HOME/.gitlab-lab-token")
API="http://gitlab.localhost:8888/api/v4"

if curl -sf --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" "$API/projects/root%2Flmilando-iot-conf" >/dev/null; then
  echo "Projet root/lmilando-iot-conf deja present"
else
  curl -s --request POST --header "PRIVATE-TOKEN: ${GITLAB_TOKEN}" \
    --data "name=lmilando-iot-conf&path=lmilando-iot-conf&visibility=public&initialize_with_readme=false" \
    "$API/projects" | jq '{path_with_namespace, visibility, default_branch, http_url_to_repo}'
fi

# Lecture anonyme
GIT_TERMINAL_PROMPT=0 git ls-remote http://gitlab.localhost:8888/root/lmilando-iot-conf.git
echo "lecture anonyme : code retour $?"

