#!/usr/bin/bash

echo "GitLab root password: $(sudo kubectl -n gitlab get secret gitlab-root-password -o jsonpath='{.data.root-password}' | base64 -d)"

