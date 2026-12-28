#!/usr/bin/env bash

set -euo pipefail

node_ip="$1"
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

curl -sfL https://get.k3s.io |
  INSTALL_K3S_EXEC="--flannel-backend=none --disable-network-policy --node-ip=${node_ip} --advertise-address=${node_ip} --write-kubeconfig-mode=644 --disable-kube-proxy --disable=traefik" sh -
echo "export KUBECONFIG=${KUBECONFIG}" > /etc/profile.d/k3s.sh
sudo chmod 644 $KUBECONFIG

cd /tmp
cli_version=$(curl -sf https://raw.githubusercontent.com/cilium/cilium-cli/main/stable.txt)
cli_arch=amd64
if [ "$(uname -m)" = "aarch64" ]; then cli_arch=arm64; fi
archive="cilium-linux-${cli_arch}.tar.gz"

curl -L --fail --remote-name-all "https://github.com/cilium/cilium-cli/releases/download/${cli_version}/${archive}"{,.sha256sum}
sha256sum --check "${archive}.sha256sum"
tar xzf "${archive}" -C /usr/local/bin
rm "${archive}" "${archive}.sha256sum"

context="sourceContext=pod;destinationContext=pod"

if ! kubectl -n kube-system get daemonset cilium >/dev/null 2>&1; then
  cilium install \
    --set ipam.operator.clusterPoolIPv4PodCIDRList="10.42.0.0/16" \
    --set k8sServiceHost="${node_ip}" \
    --set k8sServicePort=6443 \
    --set kubeProxyReplacement=true \
    --set ingressController.enabled=true \
    --set ingressController.loadbalancerMode=shared \
    --set ingressController.service.type=NodePort \
    --set ingressController.service.insecureNodePort=30080 \
    --set hubble.relay.enabled=true \
    --set hubble.metrics.enabled="{drop:${context},tcp:${context},flow:${context}}" \
    
fi

if [ -f /vagrant/sealed-key.yaml ]; then
  kubectl apply -f /vagrant/sealed-key.yaml
fi
kubectl apply -f https://github.com/bitnami/sealed-secrets/releases/download/v0.41.2/controller.yaml

./namespaces.sh