.PHONY: build clean install dev test help minikube-setup minikube-clean

# Makefile for K8s MCP Server
# License: Apache License 2.0

# Variables
BINARY_NAME=k8s-mcp-server
BUILD_DIR=./bin
INSTALL_DIR=$(HOME)/.claude-desktop
CONFIG_FILE=$(INSTALL_DIR)/claude_desktop_config.json
KUBECONFIG_PATH=$(HOME)/.kube/config

help:
	@echo "K8s MCP Server - Makefile targets:"
	@echo ""
	@echo "Build & Install:"
	@echo "  make build              - Compile the MCP server"
	@echo "  make clean              - Remove build artifacts"
	@echo "  make install            - Install and configure for Claude Desktop"
	@echo "  make dev                - Build and test the server"
	@echo "  make test               - Test the server with a sample request"
	@echo ""
	@echo "Kubernetes Setup (optional):"
	@echo "  make minikube-setup     - Setup fresh minikube cluster"
	@echo "  make minikube-clean     - Delete and clean minikube"
	@echo ""
	@echo "  make help               - Show this help message"
	@echo ""

build:
	@echo "Building $(BINARY_NAME)..."
	@mkdir -p $(BUILD_DIR)
	@go mod tidy
	@go build -o $(BUILD_DIR)/$(BINARY_NAME)
	@echo "Build complete: $(BUILD_DIR)/$(BINARY_NAME)"

clean:
	@echo "Cleaning build artifacts..."
	@rm -rf $(BUILD_DIR)
	@echo "Clean complete"

dev: build
	@echo "Development build ready at: $(BUILD_DIR)/$(BINARY_NAME)"

test: build
	@echo "Testing server..."
	@echo '{"jsonrpc": "2.0", "id": 1, "method": "list_namespaces", "params": {}}' | $(BUILD_DIR)/$(BINARY_NAME)

minikube-clean:
	@echo "Cleaning minikube..."
	@minikube delete || true
	@minikube config unset memory || true
	@minikube config unset cpus || true
	@echo "Minikube cleaned"

minikube-setup: minikube-clean
	@echo "Setting up minikube cluster..."
	@minikube start --cpus=4 --memory=8192 --kubernetes-version=v1.35.0 --driver=docker
	@echo "Minikube cluster ready!"
	@minikube status
	@echo ""
	@echo "Test with: kubectl get namespaces"

install: build
	@echo "Installing for Claude Desktop..."
	@mkdir -p $(INSTALL_DIR)
	@echo "Creating configuration file..."
	@echo '{' > $(CONFIG_FILE).tmp
	@echo '  "mcpServers": {' >> $(CONFIG_FILE).tmp
	@echo '    "kubernetes-manager": {' >> $(CONFIG_FILE).tmp
	@echo '      "command": "$(PWD)/$(BUILD_DIR)/$(BINARY_NAME)",' >> $(CONFIG_FILE).tmp
	@echo '      "env": {' >> $(CONFIG_FILE).tmp
	@echo '        "KUBECONFIG": "$(KUBECONFIG_PATH)"' >> $(CONFIG_FILE).tmp
	@echo '      }' >> $(CONFIG_FILE).tmp
	@echo '    }' >> $(CONFIG_FILE).tmp
	@echo '  }' >> $(CONFIG_FILE).tmp
	@echo '}' >> $(CONFIG_FILE).tmp
	@mv $(CONFIG_FILE).tmp $(CONFIG_FILE)
	@echo "Installed at: $(CONFIG_FILE)"
	@echo ""
	@echo "Configuration:"
	@cat $(CONFIG_FILE) | grep -v "^$$"
	@echo ""
	@echo "Please restart Claude Desktop to apply changes"

.DEFAULT_GOAL := help
