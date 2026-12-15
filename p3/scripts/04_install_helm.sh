#!/usr/bin/bash

set -euo pipefail

sudo apt update
sudo apt install snapd

sudo snap install snapd
sudo snap install hello-world

sudo snap install helm --classic
helm version
