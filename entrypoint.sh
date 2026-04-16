#!/bin/bash
set -e

CLUSTER_NAME="octopus-argo-demo"
ARGOCD_NODEPORT=30443
CONTROL_PLANE="${CLUSTER_NAME}-control-plane"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m'

step()  { echo -e "\n${GREEN}━━━ $1 ━━━${NC}\n"; }
info()  { echo -e "${CYAN}→ $1${NC}"; }
warn()  { echo -e "${YELLOW}⚠ $1${NC}"; }
fail()  { echo -e "${RED}✖ $1${NC}"; }

# ----------------------------------------------------------
step "1/3  KinD cluster"
# ----------------------------------------------------------
if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
  info "Cluster '${CLUSTER_NAME}' already exists."
else
  info "Creating cluster '${CLUSTER_NAME}'..."
  cat <<EOF | kind create cluster --name "${CLUSTER_NAME}" --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  extraPortMappings:
  - containerPort: ${ARGOCD_NODEPORT}
    hostPort: ${ARGOCD_NODEPORT}
    protocol: TCP
EOF
fi

# ----------------------------------------------------------
step "2/3  Networking fix"
# ----------------------------------------------------------
if ! docker network inspect kind -f '{{range .Containers}}{{.Name}} {{end}}' 2>/dev/null | grep -q "$(hostname)"; then
  docker network connect kind "$(hostname)"
  info "Connected toolbox to 'kind' network."
else
  info "Already on 'kind' network."
fi

sed -i "s|https://127.0.0.1:.*|https://${CONTROL_PLANE}:6443|" ~/.kube/config 2>/dev/null || true
info "Kubeconfig points to ${CONTROL_PLANE}:6443"

# ----------------------------------------------------------
step "3/3  Cluster connectivity"
# ----------------------------------------------------------
if kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null 2>&1; then
  info "Cluster is reachable."
  kubectl get nodes
else
  fail "Cannot reach cluster. Is Docker Desktop running?"
fi

# ----------------------------------------------------------
# If ArgoCD is already installed, show credentials
# ----------------------------------------------------------
if kubectl get namespace argocd >/dev/null 2>&1; then
  echo ""
  ARGOCD_PWD=$(kubectl get secret argocd-initial-admin-secret -n argocd \
    -o jsonpath="{.data.password}" | base64 -d 2>/dev/null) || true
  if [ -n "$ARGOCD_PWD" ]; then
    echo -e "${GREEN}ArgoCD is installed.${NC}"
    echo -e "  UI:        ${CYAN}https://localhost:${ARGOCD_NODEPORT}${NC}"
    echo -e "  Username:  ${CYAN}admin${NC}"
    echo -e "  Password:  ${CYAN}${ARGOCD_PWD}${NC}"
  fi
else
  echo ""
  echo -e "${YELLOW}ArgoCD is not installed yet. Run:${NC}"
  echo -e "  ${CYAN}setup-demo.sh${NC}"
fi

echo ""
echo -e "${GREEN}Ready.${NC} Available commands:"
echo -e "  ${CYAN}setup-demo.sh${NC}   — install ArgoCD + generate JWT token for Octopus"
echo -e "  ${CYAN}teardown.sh${NC}     — delete the cluster"
echo ""

# Drop into interactive shell
exec /bin/bash
