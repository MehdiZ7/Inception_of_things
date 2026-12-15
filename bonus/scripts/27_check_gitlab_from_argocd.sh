#!/usr/bin/bash

sudo kubectl -n argocd exec deploy/argocd-repo-server -c argocd-repo-server -- \
  git ls-remote http://gitlab.gitlab.svc.cluster.local/root/lmilando-iot-conf.git
git -C "$HOME/gitlab-repos/lmilando-iot-conf" log -1 --format=%H

