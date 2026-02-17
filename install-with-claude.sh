#!/bin/bash

# Installation script for K8s MCP Server in Claude Desktop
# This script builds the server and configures it for use in Claude Desktop
# License: Apache License 2.0

set -e

echo "Installing K8s MCP Server for Claude Desktop..."
echo ""

# Check if Claude Desktop config directory exists
CLAUDE_DIR="$HOME/.claude-desktop"
if [ ! -d "$CLAUDE_DIR" ]; then
    echo "Creating Claude Desktop config directory..."
    mkdir -p "$CLAUDE_DIR"
fi

# Build the binary
echo "Building the k8s-mcp-server..."
make build

# Get absolute path to the binary
BINARY_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/bin/k8s-mcp-server"
KUBECONFIG="${KUBECONFIG:-$HOME/.kube/config}"

# Create or update the configuration
CONFIG_FILE="$CLAUDE_DIR/claude_desktop_config.json"

echo "Creating configuration file: $CONFIG_FILE"

# Backup existing config if it exists
if [ -f "$CONFIG_FILE" ]; then
    echo "Backing up existing config to $CONFIG_FILE.backup"
    cp "$CONFIG_FILE" "$CONFIG_FILE.backup"
fi

# Create the new config
cat > "$CONFIG_FILE" << EOF
{
  "mcpServers": {
    "kubernetes-manager": {
      "command": "$BINARY_PATH",
      "env": {
        "KUBECONFIG": "$KUBECONFIG"
      }
    }
  }
}
EOF

echo "Installation complete!"
echo ""
echo "Configuration saved to: $CONFIG_FILE"
echo ""
echo "Configuration:"
cat "$CONFIG_FILE" | jq '.' 2>/dev/null || cat "$CONFIG_FILE"
echo ""
echo "Next steps:"
echo "  1. Restart Claude Desktop for changes to take effect"
echo "  2. The k8s MCP server will be available in Claude"
echo "  3. You can test with: ./bin/k8s-mcp-server < test.json"
echo ""
