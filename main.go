package main

import (
	"bufio"
	"context"
	"encoding/json"
	"fmt"
	"os"

	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	"k8s.io/client-go/kubernetes"
	"k8s.io/client-go/tools/clientcmd"
)

func main() {
	kubeconfig := os.Getenv("KUBECONFIG")
	if kubeconfig == "" {
		home := os.Getenv("HOME")
		if home == "" {
			fmt.Fprintf(os.Stderr, "Error: HOME environment variable not set\n")
			os.Exit(1)
		}
		kubeconfig = home + "/.kube/config"
	}

	config, err := clientcmd.BuildConfigFromFlags("", kubeconfig)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error loading kubeconfig: %v\n", err)
		os.Exit(1)
	}

	clientset, err := kubernetes.NewForConfig(config)
	if err != nil {
		fmt.Fprintf(os.Stderr, "Error creating Kubernetes clientset: %v\n", err)
		os.Exit(1)
	}

	ctx := context.Background()
	scanner := bufio.NewScanner(os.Stdin)

	// Handle stdin for JSON-RPC requests
	for scanner.Scan() {
		line := scanner.Text()
		var request map[string]interface{}
		if err := json.Unmarshal([]byte(line), &request); err != nil {
			sendError(request, "Invalid JSON")
			continue
		}

		method, ok := request["method"].(string)
		if !ok {
			sendError(request, "No method specified")
			continue
		}

		params, ok := request["params"].(map[string]interface{})
		if !ok {
			params = make(map[string]interface{})
		}

		result := handleMethod(ctx, clientset, method, params)
		response := map[string]interface{}{
			"jsonrpc": "2.0",
			"id":      request["id"],
			"result":  result,
		}

		if result == nil {
			response["error"] = "Method not found"
		}

		data, _ := json.Marshal(response)
		fmt.Println(string(data))
	}
}

func handleMethod(ctx context.Context, clientset *kubernetes.Clientset, method string, params map[string]interface{}) interface{} {
	switch method {
	case "list_pods":
		return listPods(ctx, clientset, params)
	case "list_namespaces":
		return listNamespaces(ctx, clientset)
	case "list_deployments":
		return listDeployments(ctx, clientset, params)
	case "list_services":
		return listServices(ctx, clientset, params)
	case "get_pod_info":
		return getPodInfo(ctx, clientset, params)
	default:
		return nil
	}
}

func sendError(request map[string]interface{}, message string) {
	response := map[string]interface{}{
		"jsonrpc": "2.0",
		"id":      request["id"],
		"error": map[string]interface{}{
			"code":    -32700,
			"message": message,
		},
	}
	data, _ := json.Marshal(response)
	fmt.Println(string(data))
}

func getNamespace(params map[string]interface{}) string {
	if ns, ok := params["namespace"].(string); ok && ns != "" {
		return ns
	}
	return "default"
}

func listPods(ctx context.Context, clientset *kubernetes.Clientset, params map[string]interface{}) interface{} {
	namespace := getNamespace(params)
	pods, err := clientset.CoreV1().Pods(namespace).List(ctx, metav1.ListOptions{})
	if err != nil {
		return map[string]string{"error": err.Error()}
	}

	var podList []map[string]string
	for _, pod := range pods.Items {
		podList = append(podList, map[string]string{
			"name":   pod.Name,
			"status": string(pod.Status.Phase),
		})
	}
	return map[string]interface{}{
		"namespace": namespace,
		"pods":      podList,
	}
}

func listNamespaces(ctx context.Context, clientset *kubernetes.Clientset) interface{} {
	namespaces, err := clientset.CoreV1().Namespaces().List(ctx, metav1.ListOptions{})
	if err != nil {
		return map[string]string{"error": err.Error()}
	}

	var nsList []map[string]string
	for _, ns := range namespaces.Items {
		nsList = append(nsList, map[string]string{
			"name":   ns.Name,
			"status": string(ns.Status.Phase),
		})
	}
	return map[string]interface{}{
		"namespaces": nsList,
	}
}

func listDeployments(ctx context.Context, clientset *kubernetes.Clientset, params map[string]interface{}) interface{} {
	namespace := getNamespace(params)
	deployments, err := clientset.AppsV1().Deployments(namespace).List(ctx, metav1.ListOptions{})
	if err != nil {
		return map[string]string{"error": err.Error()}
	}

	var depList []map[string]interface{}
	for _, dep := range deployments.Items {
		depList = append(depList, map[string]interface{}{
			"name":      dep.Name,
			"desired":   *dep.Spec.Replicas,
			"ready":     dep.Status.ReadyReplicas,
			"available": dep.Status.AvailableReplicas,
			"updated":   dep.Status.UpdatedReplicas,
		})
	}
	return map[string]interface{}{
		"namespace":   namespace,
		"deployments": depList,
	}
}

func listServices(ctx context.Context, clientset *kubernetes.Clientset, params map[string]interface{}) interface{} {
	namespace := getNamespace(params)
	services, err := clientset.CoreV1().Services(namespace).List(ctx, metav1.ListOptions{})
	if err != nil {
		return map[string]string{"error": err.Error()}
	}

	var svcList []map[string]interface{}
	for _, svc := range services.Items {
		var ports []map[string]interface{}
		for _, port := range svc.Spec.Ports {
			ports = append(ports, map[string]interface{}{
				"port":     port.Port,
				"protocol": string(port.Protocol),
			})
		}
		svcList = append(svcList, map[string]interface{}{
			"name":  svc.Name,
			"type":  string(svc.Spec.Type),
			"ports": ports,
		})
	}
	return map[string]interface{}{
		"namespace": namespace,
		"services":  svcList,
	}
}

func getPodInfo(ctx context.Context, clientset *kubernetes.Clientset, params map[string]interface{}) interface{} {
	namespace := getNamespace(params)
	podName, ok := params["pod_name"].(string)
	if !ok || podName == "" {
		return map[string]string{"error": "pod_name is required"}
	}

	pod, err := clientset.CoreV1().Pods(namespace).Get(ctx, podName, metav1.GetOptions{})
	if err != nil {
		return map[string]string{"error": err.Error()}
	}

	var containers []map[string]string
	for _, container := range pod.Spec.Containers {
		containers = append(containers, map[string]string{
			"name":  container.Name,
			"image": container.Image,
		})
	}

	var conditions []map[string]string
	for _, condition := range pod.Status.Conditions {
		conditions = append(conditions, map[string]string{
			"type":   string(condition.Type),
			"status": string(condition.Status),
		})
	}

	return map[string]interface{}{
		"name":       pod.Name,
		"namespace":  pod.Namespace,
		"status":     string(pod.Status.Phase),
		"node":       pod.Spec.NodeName,
		"ip":         pod.Status.PodIP,
		"containers": containers,
		"conditions": conditions,
	}
}
