#!/usr/bin/bash

k3d && exit 0
wget -q -O - https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash
