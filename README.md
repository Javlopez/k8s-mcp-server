# K8s MCP Server

A Model Context Protocol (MCP) server that provides Kubernetes cluster introspection tools via JSON-RPC over stdio.

## Installation in Claude Desktop

```bash
./install.sh
```

Or manually:

```bash
make build
make install
```

See [INSTALL.md](INSTALL.md) for detailed instructions.

## Development

### Build

```bash
make build
# or
go build -o bin/k8s-mcp-server
```

### Run

```bash
./bin/k8s-mcp-server
```

### Test

```bash
make test
# or manually
echo '{"jsonrpc": "2.0", "id": 1, "method": "list_namespaces", "params": {}}' | ./bin/k8s-mcp-server
```

The server reads JSON-RPC requests from stdin and outputs responses to stdout.

## Available Methods

### list_pods
Lists all pods in a specific namespace.

Parameters:
- namespace (string, optional): Namespace to query. Defaults to "default"

### list_namespaces
Lists all namespaces in the cluster.

### list_deployments
Lists all deployments in a specific namespace.

Parameters:
- namespace (string, optional): Namespace to query. Defaults to "default"

### list_services
Lists all services in a specific namespace.

Parameters:
- namespace (string, optional): Namespace to query. Defaults to "default"

### get_pod_info
Gets detailed information about a specific pod.

Parameters:
- namespace (string, optional): Namespace. Defaults to "default"
- pod_name (string, required): Name of the pod

## License

Apache License 2.0 - See LICENSE file for details.
