#!/bin/bash

echo "Testing One-Line Explainer AI"
echo "=============================="

# Test health endpoint
echo -e "\n1. Testing health endpoint..."
curl -s http://localhost:8080/health | python3 -m json.tool

# Test generate endpoint with different prompts
echo -e "\n2. Testing explanation generation..."

echo -e "\nTest 1: What is Kubernetes?"
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is Kubernetes?"}' | python3 -m json.tool

echo -e "\nTest 2: What is Docker?"
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is Docker?"}' | python3 -m json.tool

echo -e "\nTest 3: What is FastAPI?"
curl -X POST http://localhost:8080/generate \
  -H "Content-Type: application/json" \
  -d '{"prompt": "What is FastAPI?"}' | python3 -m json.tool

echo -e "\n=============================="
echo "Testing complete!"
