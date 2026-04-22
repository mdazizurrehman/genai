#!/bin/bash

set -e

echo "=========================================="
echo "One-Line Explainer AI - Deployment Script"
echo "=========================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Step 1: Create KIND cluster
echo -e "\n${YELLOW}Step 1: Creating KIND cluster...${NC}"
if kind get clusters | grep -q "genai-cluster"; then
    echo "Cluster 'genai-cluster' already exists. Deleting it first..."
    kind delete cluster --name genai-cluster
fi

kind create cluster --config kind-config.yaml
echo -e "${GREEN}✓ KIND cluster created${NC}"

# Step 2: Build Docker image
echo -e "\n${YELLOW}Step 2: Building Docker image...${NC}"
docker build -t explainer-api:latest .
echo -e "${GREEN}✓ Docker image built${NC}"

# Step 3: Load image into KIND
echo -e "\n${YELLOW}Step 3: Loading image into KIND cluster...${NC}"
kind load docker-image explainer-api:latest --name genai-cluster
echo -e "${GREEN}✓ Image loaded into KIND${NC}"

# Step 4: Deploy Ollama
echo -e "\n${YELLOW}Step 4: Deploying Ollama...${NC}"
kubectl apply -f k8s/ollama-deployment.yaml
echo "Waiting for Ollama pod to be ready..."
kubectl wait --for=condition=ready pod -l app=ollama --timeout=120s
echo -e "${GREEN}✓ Ollama deployed${NC}"

# Step 5: Pull Ollama model
echo -e "\n${YELLOW}Step 5: Pulling Ollama model (this may take a few minutes)...${NC}"
kubectl apply -f k8s/ollama-init-job.yaml
echo "Waiting for model pull job to complete..."
kubectl wait --for=condition=complete job/ollama-pull-model --timeout=600s || echo "Job may still be running"
echo -e "${GREEN}✓ Model pull initiated${NC}"

# Step 6: Deploy FastAPI application
echo -e "\n${YELLOW}Step 6: Deploying FastAPI application...${NC}"
kubectl apply -f k8s/fastapi-deployment.yaml
echo "Waiting for API pods to be ready..."
kubectl wait --for=condition=ready pod -l app=explainer-api --timeout=120s
echo -e "${GREEN}✓ FastAPI application deployed${NC}"

# Step 7: Display status
echo -e "\n${YELLOW}Step 7: Deployment Status${NC}"
echo "----------------------------------------"
kubectl get nodes
echo ""
kubectl get pods
echo ""
kubectl get svc

# Step 8: Display access information
echo -e "\n${GREEN}=========================================="
echo "Deployment Complete!"
echo "==========================================${NC}"
echo ""
echo "Access the API at: http://localhost:8080"
echo ""
echo "Test with:"
echo '  curl -X POST http://localhost:8080/generate \\'
echo '    -H "Content-Type: application/json" \\'
echo '    -d '"'"'{"prompt": "What is Kubernetes?"}'"'"
echo ""
echo "Or use port-forward:"
echo "  kubectl port-forward svc/explainer-api 8000:8000"
echo "  curl -X POST http://localhost:8000/generate \\"
echo '    -H "Content-Type: application/json" \\'
echo '    -d '"'"'{"prompt": "What is Kubernetes?"}'"'"
echo ""
echo "View logs:"
echo "  kubectl logs -l app=explainer-api -f"
echo "  kubectl logs -l app=ollama -f"
echo ""
