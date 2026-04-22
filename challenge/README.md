# One-Line Explainer AI

A GenAI application that provides concise 1-2 line explanations for any topic, deployed on Kubernetes using FastAPI and Ollama.

## Architecture

- **FastAPI**: Web framework for the API endpoints
- **Ollama**: Local LLM (llama2) for generating explanations
- **Kubernetes (KIND)**: 5-node cluster (1 control-plane + 4 workers)
- **Docker**: Containerization

## Prerequisites

- Docker installed and running
- KIND (Kubernetes in Docker) installed
- kubectl installed
- curl installed (for testing)

### Install KIND (if not already installed)

```bash
# macOS
brew install kind

# Or using Go
go install sigs.k8s.io/kind@latest
```

## Project Structure

```
.
├── app.py                          # FastAPI application
├── requirements.txt                # Python dependencies
├── Dockerfile                      # Container image definition
├── kind-config.yaml               # KIND cluster configuration
├── k8s/
│   ├── ollama-deployment.yaml     # Ollama deployment & service
│   ├── fastapi-deployment.yaml    # FastAPI deployment & service
│   └── ollama-init-job.yaml       # Job to pull Ollama model
├── deploy.sh                       # Automated deployment script
├── test.sh                         # Testing script
├── cleanup.sh                      # Cleanup script
└── README.md                       # This file
```

## Quick Start

### 1. Automated Deployment

Make the deployment script executable and run it:

```bash
chmod +x deploy.sh test.sh cleanup.sh
./deploy.sh
```

This script will:
1. Create a 5-node KIND cluster
2. Build the Docker image
3. Load the image into KIND
4. Deploy Ollama
5. Pull the llama2 model
6. Deploy the FastAPI application
7. Display access information

### 2. Manual Deployment

If you prefer manual steps:

#### Create KIND Cluster

```bash
kind create cluster --config kind-config.yaml
```

#### Build and Load Docker Image

```bash
docker build -t explainer-api:latest .
kind load docker-image explainer-api:latest --name genai-cluster
```

#### Deploy to Kubernetes

```bash
# Deploy Ollama
kubectl apply -f k8s/ollama-deployment.yaml

# Wait for Ollama to be ready
kubectl wait --for=condition=ready pod -l app=ollama --timeout=120s

# Pull the model
kubectl apply -f k8s/ollama-init-job.yaml

# Deploy FastAPI app
kubectl apply -f k8s/fastapi-deployment.yaml

# Wait for API to be ready
kubectl wait --for=condition=ready pod -l app=explainer-api --timeout=120s
```

## Testing

### Using the Test Script

```bash
./test.sh
```

### Manual Testing

#### Health Check

```bash
curl http://localhost:8080/health
```

#### Generate Explanation

```bash
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is Kubernetes?"}'
```

Expected response:
```json
{
  "explanation": "Kubernetes is a platform that automates deployment and scaling of containerized applications."
}
```

### More Test Examples

```bash
# Docker
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is Docker?"}'

# FastAPI
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is FastAPI?"}'

# Microservices
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What are microservices?"}'
```

### Using Port-Forward (Alternative)

```bash
kubectl port-forward svc/explainer-api 8000:8000

# In another terminal
curl -X POST http://localhost:8000/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is Kubernetes?"}'
```

## API Endpoints

### GET /
Health check endpoint

**Response:**
```json
{
  "status": "ok",
  "service": "One-Line Explainer AI"
}
```

### GET /health
Detailed health check

**Response:**
```json
{
  "status": "ok",
  "ollama_host": "http://ollama:11434",
  "ollama_status": "connected",
  "model": "llama2"
}
```

### POST /generate
Generate a one-line explanation

**Request:**
```json
{
  "prompt": "What is Kubernetes?"
}
```

**Response:**
```json
{
  "explanation": "Kubernetes is a platform that automates deployment and scaling of containerized applications."
}
```

## Monitoring

### View Cluster Status

```bash
# Get nodes
kubectl get nodes

# Get pods
kubectl get pods

# Get services
kubectl get svc

# Describe pod
kubectl describe pod -l app=explainer-api
```

### View Logs

```bash
# FastAPI logs
kubectl logs -l app=explainer-api -f

# Ollama logs
kubectl logs -l app=ollama -f

# Model pull job logs
kubectl logs job/ollama-pull-model
```

## Troubleshooting

### Ollama Model Not Ready

If you get connection errors, the model might still be downloading:

```bash
# Check Ollama logs
kubectl logs -l app=ollama -f

# Check if model is available
kubectl exec -it deployment/ollama -- ollama list
```

### API Not Responding

```bash
# Check pod status
kubectl get pods -l app=explainer-api

# Check logs
kubectl logs -l app=explainer-api

# Restart deployment
kubectl rollout restart deployment/explainer-api
```

### Port Already in Use

If port 8080 is already in use:

```bash
# Use port-forward instead
kubectl port-forward svc/explainer-api 8001:8000

# Test on different port
curl http://localhost:8001/health
```

## Scaling

### Scale FastAPI Deployment

```bash
# Scale to 3 replicas
kubectl scale deployment/explainer-api --replicas=3

# Verify
kubectl get pods -l app=explainer-api
```

## Cleanup

### Using Cleanup Script

```bash
./cleanup.sh
```

### Manual Cleanup

```bash
# Delete KIND cluster
kind delete cluster --name genai-cluster

# Remove Docker image (optional)
docker rmi explainer-api:latest
```

## Configuration

### Environment Variables

The FastAPI application supports these environment variables:

- `OLLAMA_HOST`: Ollama service URL (default: `http://localhost:11434`)
- `OLLAMA_MODEL`: Model to use (default: `llama2`)

### Customizing the Model

To use a different Ollama model, update:

1. `k8s/ollama-init-job.yaml` - change model name in the pull command
2. `k8s/fastapi-deployment.yaml` - change `OLLAMA_MODEL` environment variable

## Performance Notes

- First request after deployment may be slow while the model loads
- Subsequent requests should be faster
- Ollama requires significant memory (2-4GB)
- Consider using smaller models like `tinyllama` for resource-constrained environments

## License

This project is for educational purposes.

## Author

Created for Agentic AI for Kubernetes training challenge.
