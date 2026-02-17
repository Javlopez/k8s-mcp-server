#!/bin/bash

# Minikube setup script for k8s-mcp-server
# This script configures a fresh Kubernetes cluster for the MCP server
# License: Apache License 2.0

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "K8s MCP Server - Minikube Setup"
echo ""

# Check if minikube is installed
if ! command -v minikube &> /dev/null; then
    echo "ERROR: minikube is not installed"
    echo ""
    echo "Install minikube from: https://minikube.sigs.k8s.io/docs/start/"
    exit 1
fi

# Check if docker is installed
if ! command -v docker &> /dev/null; then
    echo "ERROR: Docker is not installed"
    echo ""
    echo "Install Docker from: https://docs.docker.com/get-docker/"
    exit 1
fi

echo "Current status:"
minikube status 2>/dev/null || echo "No cluster running"
echo ""

# Ask user if they want to clean
read -p "Delete existing minikube cluster? (y/N) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Cleaning minikube..."
    minikube delete || true
    minikube config unset memory || true
    minikube config unset cpus || true
    echo "Cleanup complete"
    echo ""
fi

# Start minikube
echo "Starting minikube cluster..."
echo "  - Kubernetes version: v1.35.0"
echo "  - CPUs: 4"
echo "  - Memory: 8192 MB"
echo ""

minikube start \
    --cpus=4 \
    --memory=8192 \
    --kubernetes-version=v1.35.0 \
    --driver=docker

echo ""
echo "Minikube cluster is ready!"
echo ""

# Show status
echo "Cluster status:"
minikube status
echo ""

# Show kubeconfig
echo "Kubeconfig location:"
echo "$(kubectl config view --minify --flatten | head -1)"
echo ""

# Show nodes
echo "Nodes:"
kubectl get nodes
echo ""

# Show namespaces
echo "Namespaces:"
kubectl get namespaces
echo ""

# Test if our MCP server can connect
echo "Testing MCP server connectivity..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/bin/k8s-mcp-server" ]; then
    OUTPUT=$(echo '{"jsonrpc": "2.0", "id": 1, "method": "list_namespaces", "params": {}}' | "$SCRIPT_DIR/bin/k8s-mcp-server" 2>&1 || true)
    if echo "$OUTPUT" | grep -q "namespaces"; then
        echo "MCP server can connect to cluster!"
    else
        echo "WARNING: MCP server connection test inconclusive"
        echo "   (This might be normal if cluster is still initializing)"
    fi
else
    echo "Build the server first with: make build"
fi

echo ""
echo "Setup complete!"
echo ""
echo "Next steps:"
echo "  1. Build the MCP server: make build"
echo "  2. Install to Claude: make install"
echo "  3. Restart Claude Desktop"
echo ""
echo "Useful commands:"
echo "  kubectl get namespaces"
echo "  kubectl get pods -A"
echo "  minikube dashboard"
echo "  minikube ssh"
echo ""
