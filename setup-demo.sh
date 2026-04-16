#!/bin/bash
set -e

CLUSTER_NAME="octopus-argo-demo"
ARGOCD_NODEPORT=30443

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

step() { echo -e "\n${GREEN}━━━ $1 ━━━${NC}\n"; }
info() { echo -e "${CYAN}→ $1${NC}"; }

# Preflight check
if ! kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null 2>&1; then
  echo -e "${YELLOW}Cluster not reachable. Did the entrypoint run?${NC}"
  exit 1
fi

# ----------------------------------------------------------
step "1/5  Installing ArgoCD"
# ----------------------------------------------------------
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

info "Waiting for ArgoCD pods (this may take a few minutes)..."
kubectl wait --for=condition=available --timeout=300s \
  deployment -l app.kubernetes.io/part-of=argocd -n argocd

# ----------------------------------------------------------
step "2/5  Enabling apiKey on admin account"
# ----------------------------------------------------------
kubectl patch configmap argocd-cm -n argocd --type merge -p \
  '{"data": {"accounts.admin": "apiKey, login"}}'

kubectl rollout restart deployment argocd-server -n argocd
kubectl wait --for=condition=available --timeout=120s deployment/argocd-server -n argocd

# ----------------------------------------------------------
step "3/5  Exposing ArgoCD UI on NodePort ${ARGOCD_NODEPORT}"
# ----------------------------------------------------------
kubectl patch svc argocd-server -n argocd -p \
  "{\"spec\": {\"type\": \"NodePort\", \"ports\": [{\"port\": 443, \"nodePort\": ${ARGOCD_NODEPORT}}]}}"

# ----------------------------------------------------------
step "4/5  Retrieving admin password"
# ----------------------------------------------------------
ARGOCD_PWD=$(kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath="{.data.password}" | base64 -d)

# ----------------------------------------------------------
step "5/5  Generating JWT token"
# ----------------------------------------------------------
# Kill any stale port-forwards
kill %1 2>/dev/null || true
sleep 1

kubectl port-forward svc/argocd-server -n argocd 8080:443 &
PF_PID=$!
sleep 4

argocd login localhost:8080 --insecure --username admin --password "${ARGOCD_PWD}"
JWT_TOKEN=$(argocd account generate-token --account admin)

kill $PF_PID 2>/dev/null || true
wait $PF_PID 2>/dev/null || true

# ----------------------------------------------------------
# Summary
# ----------------------------------------------------------
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  ArgoCD Demo Environment Ready                             ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}                                                              ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  ArgoCD UI:  ${CYAN}https://localhost:${ARGOCD_NODEPORT}${NC}                      ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  Username:   ${CYAN}admin${NC}                                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}  Password:   ${CYAN}${ARGOCD_PWD}${NC}                          ${GREEN}║${NC}"
echo -e "${GREEN}║${NC}                                                              ${GREEN}║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║${NC}  ${YELLOW}JWT Token for Octopus:${NC}                                      ${GREEN}║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${CYAN}${JWT_TOKEN}${NC}"
echo ""
echo -e "${YELLOW}Next steps in Octopus:${NC}"
echo "  1. Go to Infrastructure → Argo CD Instances → Add"
echo "  2. Use these settings:"
echo "       Name:       demo-argocd"
echo "       API URL:    argocd-server.argocd.svc.cluster.local"
echo "       Web URL:    https://localhost:${ARGOCD_NODEPORT}"
echo "       JWT Token:  (paste the token above)"
echo "  3. Copy the generated Helm command from Octopus"
echo "  4. Run it in this container, adding:"
echo "       --set gateway.argocd.insecure=\"true\""
echo ""
