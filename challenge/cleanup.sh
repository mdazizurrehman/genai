#!/bin/bash

echo "Cleaning up One-Line Explainer AI deployment..."

# Delete KIND cluster
if kind get clusters | grep -q "genai-cluster"; then
    echo "Deleting KIND cluster 'genai-cluster'..."
    kind delete cluster --name genai-cluster
    echo "✓ Cluster deleted"
else
    echo "Cluster 'genai-cluster' not found"
fi

# Optionally remove Docker image
read -p "Do you want to remove the Docker image 'explainer-api:latest'? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    docker rmi explainer-api:latest 2>/dev/null || echo "Image not found"
    echo "✓ Docker image removed"
fi

echo "Cleanup complete!"
