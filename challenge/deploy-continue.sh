#!/bin/bash

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}Continuing deployment from Step 5...${NC}"

# Wait for Ollama with progress
echo -e "\n${YELLOW}Waiting for Ollama pod (image pull in progress)...${NC}"
echo "This may take several minutes as the Ollama image is large (~4GB)"
echo ""

while true; do
    STATUS=$(kubectl get pods -l app=ollama -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "NotFound")
    if [ "$STATUS" == "Running" ]; then
        echo -e "${GREEN}✓ Ollama pod is running${NC}"
        break
    elif [ "$STATUS" == "Failed" ] || [ "$STATUS" == "Error" ]; then
        echo -e "Pod failed. Status: $STATUS"
        kubectl describe pod -l app=ollama
        exit 1
    else
        echo -n "."
        sleep 5
    fi
done

# Step 5: Pull Ollama model
echo -e "\n${YELLOW}Step 5: Pulling Ollama model...${NC}"
kubectl apply -f k8s/ollama-init-job.yaml
echo "Model pull job started (this runs in background)"

# Step 6: Deploy FastAPI application
echo -e "\n${YELLOW}Step 6: Deploying FastAPI application...${NC}"
kubectl apply -f k8s/fastapi-deployment.yaml

echo -e "\n${YELLOW}Waiting for API pods to be ready...${NC}"
kubectl wait --for=condition=ready pod -l app=explainer-api --timeout=120s || echo "Pods are starting..."

# Step 7: Display status
echo -e "\n${YELLOW}Deployment Status${NC}"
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
echo "View logs:"
echo "  kubectl logs -l app=explainer-api -f"
echo "  kubectl logs -l app=ollama -f"
echo ""
echo "Note: First request may take 1-2 minutes while the model loads."
echo ""
