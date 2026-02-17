# Installation Guide - K8s MCP Server in Claude Desktop

## Quick Install

```bash
./install.sh
```

This will:
1. Build the binary
2. Create ~/.claude-desktop/ directory if needed
3. Generate claude_desktop_config.json with the correct paths
4. Prompt you to restart Claude Desktop

## Manual Installation

If you prefer to set up manually:

### 1. Build the server
```bash
make build
# or
go build -o bin/k8s-mcp-server
```

### 2. Get the binary path
```bash
pwd  # Current directory
# Binary will be at: <current-dir>/bin/k8s-mcp-server
```

### 3. Create Claude Desktop config
Edit ~/.claude-desktop/claude_desktop_config.json:

```json
{
  "mcpServers": {
    "kubernetes-manager": {
      "command": "/absolute/path/to/k8s-mcp-server/bin/k8s-mcp-server",
      "env": {
        "KUBECONFIG": "/path/to/.kube/config"
      }
    }
  }
}
```

Important: Use absolute paths, not ~/

### 4. Restart Claude Desktop
Close and reopen Claude Desktop completely.

## Verification

Check if it's working:
```bash
make test
```

This should return pod information from your cluster.

## Troubleshooting

### Claude Desktop config location
- Mac: ~/.claude-desktop/claude_desktop_config.json
- Linux: ~/.claude-desktop/claude_desktop_config.json
- Windows: %APPDATA%\claude-desktop\claude_desktop_config.json

### Check if config is valid
```bash
cat ~/.claude-desktop/claude_desktop_config.json | jq .
```

### Check kubeconfig access
```bash
kubectl get namespaces
```

If this works, the MCP server should work too.

### Test the binary directly
```bash
echo '{"jsonrpc": "2.0", "id": 1, "method": "list_namespaces", "params": {}}' | ./bin/k8s-mcp-server
```

### Check Claude Desktop logs
- Mac: ~/Library/Logs/Claude/
- Linux: ~/.var/app/com.anthropic.claude/data/logs/

## Makefile targets

```bash
make help       # Show all available commands
make build      # Compile the server
make clean      # Remove build artifacts
make install    # Install to Claude Desktop (same as ./install.sh)
make dev        # Build for development
make test       # Test with sample request
make minikube-setup     # Setup fresh minikube cluster
make minikube-clean     # Delete and clean minikube
```

## Example requests

Once installed in Claude, you can ask Claude to:
- List all Kubernetes namespaces
- Show pods in kube-system namespace
- What deployments are in default namespace?
- Get information about pod nginx-123
- List all services

Claude will use the MCP tools automatically to fetch this information.
