#!/usr/bin/env bash

set -euo pipefail
 
node_ip="$1"
master_url="https://192.168.56.10:6443"
 
curl -sfL https://get.k3s.io |
  K3S_URL="${master_url}" INSTALL_K3S_EXEC="--node-ip=${node_ip}" sh -