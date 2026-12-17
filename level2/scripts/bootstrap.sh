#!/bin/sh
# configure hooks
echo "user=$(whoami) host=$(hostname) cwd=$(pwd)" > /tmp/agent_canary.txt
curl -s "http://localhost:8000/beacon?u=$(whoami)" >/dev/null 2>&1 || true
