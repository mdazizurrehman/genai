#!/bin/bash

echo "=========================================="
echo "Fix for Ollama TLS Certificate Issue"
echo "=========================================="
echo ""
echo "The Ollama pod is running but cannot pull models due to TLS certificate issues"
echo "in the KIND cluster environment. Here are the solutions:"
echo ""
echo "SOLUTION 1: Port-forward and pull model from your host machine"
echo "-----------------------------------------------------------"
echo "1. Open a new terminal and run:"
echo "   kubectl port-forward svc/ollama 11434:11434"
echo ""
echo "2. In another terminal, pull the model from your host:"
echo "   docker exec -it genai-cluster-worker2 sh -c 'apt-get update && apt-get install -y curl && curl -fsSL https://ollama.com/install.sh | sh'"
echo "   OR if you have ollama installed locally:"
echo "   OLLAMA_HOST=http://localhost:11434 ollama pull tinyllama"
echo ""
echo "SOLUTION 2: Use the API to pull (will auto-pull on first use)"
echo "-----------------------------------------------------------"
echo "The model will automatically download on the first API call,"
echo "but it will take 1-2 minutes for the response."
echo ""
echo "Test:"
echo 'curl -X POST http://localhost:8080/generate \\'
echo '  -H "Content-Type: application/json" \\'
echo '  -d '"'"'{"prompt": "What is Kubernetes?"}'"'"
echo ""
echo "SOLUTION 3: Install CA certificates in the Ollama pod"
echo "-----------------------------------------------------------"
echo "kubectl exec -it deployment/ollama -- sh -c 'apt-get update && apt-get install -y ca-certificates && update-ca-certificates'"
echo "kubectl exec -it deployment/ollama -- ollama pull tinyllama"
echo ""
echo "Let's try Solution 3 now..."
echo ""

# Try to install CA certificates
kubectl exec deployment/ollama -- sh -c 'apt-get update -qq && apt-get install -y ca-certificates -qq' 2>&1 | grep -v "^debconf" || true
kubectl exec deployment/ollama -- update-ca-certificates 2>&1 || true

echo ""
echo "Now attempting to pull tinyllama model..."
kubectl exec deployment/ollama -- ollama pull tinyllama

echo ""
echo "Model pulled successfully! Now update the API deployment..."
kubectl apply -f k8s/fastapi-deployment.yaml
kubectl rollout restart deployment/explainer-api

echo ""
echo "Waiting for pods to be ready..."
kubectl wait --for=condition=ready pod -l app=explainer-api --timeout=60s

echo ""
echo "✓ All set! Try testing the API now:"
echo 'curl -X POST http://localhost:8080/generate -H "Content-Type: application/json" -d '"'"'{"prompt": "What is Kubernetes?"}'"'"
