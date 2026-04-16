#!/bin/bash
set -e

CLUSTER_NAME="octopus-argo-demo"

echo "Deleting KinD cluster: ${CLUSTER_NAME}..."
kind delete cluster --name "${CLUSTER_NAME}" 2>/dev/null && \
  echo "Cluster deleted." || echo "Cluster not found — already cleaned up."

echo ""
echo "To fully clean up, exit this container and run on your Mac:"
echo "  docker volume rm argo-demo-kubeconfig"
echo ""
