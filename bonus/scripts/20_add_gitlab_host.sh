#!/usr/bin/bash

# gitlab.localhost -> 127.0.0.1 
grep -q 'gitlab.localhost' /etc/hosts || echo '127.0.0.1 gitlab.localhost' | sudo tee -a /etc/hosts
getent hosts gitlab.localhost

