#!/usr/bin/bash

curl -sk -o /dev/null -w "HTTP %{http_code}\n" https://localhost:8443/

curl -sk https://localhost:8443/api/version; echo
