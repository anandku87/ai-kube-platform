#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

LOG_PREFIX="[setup-dev-env]"

echo_info() { echo "$LOG_PREFIX [INFO] $*"; }
echo_warn() { echo "$LOG_PREFIX [WARN] $*"; }
echo_err() { echo "$LOG_PREFIX [ERROR] $*" >&2; }

trap 'echo_err "Script failed at line ${LINENO}."' ERR

require_sudo() {
  if ! sudo -n true 2>/dev/null; then
    echo_warn "Some install steps may require sudo. You might be prompted for your password."
  fi
}

check_cmd() {
  command -v "$1" >/dev/null 2>&1
}

install_docker() {
  echo_info "Step 1: Verify Docker is installed and start Docker service"
  if check_cmd docker; then
    echo_info "Docker found: $(docker --version 2>/dev/null || true)"
    echo_info "Attempting to start Docker service (if not running)"
    if sudo systemctl start docker 2>/dev/null; then
      echo_info "Docker service started via systemctl"
    elif sudo service docker start 2>/dev/null; then
      echo_info "Docker service started via service"
    else
      if ! pgrep -x dockerd >/dev/null 2>&1; then
        echo_warn "systemctl/service start failed; attempting to start dockerd in background"
        nohup sudo dockerd > /tmp/dockerd.log 2>&1 &
        sleep 3
      fi
    fi
    echo_info "Docker status: $(sudo systemctl is-active docker 2>/dev/null || echo "unknown")"
  else
    echo_info "Docker not found — attempting to install via apt"
    require_sudo
    sudo apt-get update
    sudo apt-get install -y ca-certificates curl gnupg lsb-release
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
      | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io
    sudo systemctl enable --now docker || true
    echo_info "Docker installed: $(docker --version 2>/dev/null || true)"
  fi
}

install_kubectl() {
  echo_info "Step 2: Install kubectl (latest stable)"
  if check_cmd kubectl; then
    echo_info "kubectl already installed: $(kubectl version --client --short 2>/dev/null || true)"
    return
  fi
  TMP_DIR=$(mktemp -d)
  STABLE=$(curl -L -s https://dl.k8s.io/release/stable.txt)
  echo_info "Installing kubectl ${STABLE}"
  curl -L --fail -o "$TMP_DIR/kubectl" "https://dl.k8s.io/release/${STABLE}/bin/linux/amd64/kubectl"
  sudo install -o root -g root -m 0755 "$TMP_DIR/kubectl" /usr/local/bin/kubectl
  rm -rf "$TMP_DIR"
  echo_info "kubectl installed: $(kubectl version --client --short)"
}

install_helm() {
  echo_info "Step 3: Install Helm v3"
  if check_cmd helm && helm version --short 2>/dev/null | grep -q "v3"; then
    echo_info "Helm v3 already installed: $(helm version --short)"
    return
  fi
  echo_info "Installing Helm v3 via official script"
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | sudo bash
  echo_info "Helm installed: $(helm version --short)"
}

install_k3d() {
  echo_info "Step 4: Install k3d"
  if check_cmd k3d; then
    echo_info "k3d already installed: $(k3d --version | head -n1)"
    return
  fi
  echo_info "Installing k3d"
  curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | sudo bash
  echo_info "k3d installed: $(k3d --version | head -n1)"
}

create_k3d_cluster() {
  echo_info "Step 5: Create a k3d cluster named: ai-platform"
  if k3d cluster list | grep -q "^ai-platform"; then
    echo_info "k3d cluster 'ai-platform' already exists — skipping creation"
  else
    echo_info "Creating k3d cluster 'ai-platform'"
    k3d cluster create ai-platform --wait
  fi
  echo_info "Waiting for cluster nodes to be Ready"
  kubectl wait --for=condition=Ready nodes --all --timeout=180s
}

verify_cluster_connectivity() {
  echo_info "Step 6: Verify cluster connectivity"
  echo_info "kubectl get nodes:"
  kubectl get nodes || true
}

install_vcluster_cli() {
  echo_info "Step 7: Install vCluster CLI"
  if check_cmd vcluster; then
    echo_info "vcluster CLI already installed: $(vcluster --version 2>/dev/null || true)"
    return
  fi
  TMP_DIR=$(mktemp -d)
  echo_info "Downloading vcluster binary"
  curl -Lo "$TMP_DIR/vcluster" "https://github.com/loft-sh/vcluster/releases/latest/download/vcluster-linux-amd64" || {
    echo_warn "Falling back to install script"
    curl -sL https://raw.githubusercontent.com/loft-sh/vcluster/main/install.sh | bash
    return
  }
  sudo install -o root -g root -m 0755 "$TMP_DIR/vcluster" /usr/local/bin/vcluster
  rm -rf "$TMP_DIR"
  echo_info "vcluster installed: $(vcluster --version)"
}

create_vcluster() {
  echo_info "Step 8: Create a vCluster named: demo-vcluster"
  NAMESPACE=demo-vcluster
  if kubectl get ns "$NAMESPACE" >/dev/null 2>&1 && vcluster list | grep -q "demo-vcluster"; then
    echo_info "vCluster 'demo-vcluster' already exists — skipping"
    return
  fi
  echo_info "Creating namespace $NAMESPACE"
  kubectl create namespace "$NAMESPACE" || true
  echo_info "Creating vcluster 'demo-vcluster' in namespace $NAMESPACE"
  vcluster create demo-vcluster -n "$NAMESPACE" --wait
}

verify_pods_running() {
  echo_info "Step 9: Verify Kubernetes pods are running"
  kubectl get pods -A || true
}

add_bitnami_repo() {
  echo_info "Step 10: Add Bitnami Helm repo"
  helm repo add bitnami https://charts.bitnami.com/bitnami || true
  helm repo update
}

deploy_nginx() {
  echo_info "Step 11: Deploy nginx using Helm"
  RELEASE=demo-nginx
  NAMESPACE=nginx-demo
  if helm ls -n "$NAMESPACE" --short | grep -q "^$RELEASE$"; then
    echo_info "Helm release '$RELEASE' already installed in namespace '$NAMESPACE' — skipping"
  else
    helm install "$RELEASE" bitnami/nginx -n "$NAMESPACE" --create-namespace --wait --timeout 180s
  fi
}

verify_nginx_pod() {
  echo_info "Step 12: Verify nginx pod status"
  NAMESPACE=nginx-demo
  echo_info "Waiting for nginx pods to be ready"
  kubectl wait --for=condition=Ready pod -l app.kubernetes.io/name=nginx -n "$NAMESPACE" --timeout=180s || \
    (echo_warn "Timed out waiting for nginx pods; showing pod status"; kubectl get pods -n "$NAMESPACE"; return 1)
  echo_info "nginx pods are Ready"
}

final_summary() {
  echo_info "Step 13: Final success summary"
  echo_info "kubectl get nodes:"
  kubectl get nodes || true
  echo
  echo_info "kubectl get pods -A:"
  kubectl get pods -A || true
  echo
  echo_info "helm list --all-namespaces:"
  helm list --all-namespaces || true
  echo_info "Setup completed successfully"
}

main() {
  require_sudo
  install_docker
  install_kubectl
  install_helm
  install_k3d
  create_k3d_cluster
  verify_cluster_connectivity
  install_vcluster_cli
  create_vcluster
  verify_pods_running
  add_bitnami_repo
  deploy_nginx
  verify_nginx_pod
  final_summary
}

main "$@" || (echo_err "One or more steps failed. Check output above."; exit 1)
