from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import httpx
import os
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="One-Line Explainer AI")

# Configuration
OLLAMA_HOST = os.getenv("OLLAMA_HOST", "http://localhost:11434")
OLLAMA_MODEL = os.getenv("OLLAMA_MODEL", "llama2")

class PromptRequest(BaseModel):
    prompt: str

class ExplanationResponse(BaseModel):
    explanation: str

@app.get("/")
async def root():
    """Health check endpoint"""
    return {"status": "ok", "service": "One-Line Explainer AI"}

@app.get("/health")
async def health():
    """Detailed health check"""
    try:
        async with httpx.AsyncClient() as client:
            response = await client.get(f"{OLLAMA_HOST}/api/tags", timeout=5.0)
            ollama_status = "connected" if response.status_code == 200 else "unavailable"
    except Exception as e:
        logger.error(f"Ollama health check failed: {e}")
        ollama_status = "unavailable"
    
    return {
        "status": "ok",
        "ollama_host": OLLAMA_HOST,
        "ollama_status": ollama_status,
        "model": OLLAMA_MODEL
    }

@app.post("/generate", response_model=ExplanationResponse)
async def generate_explanation(request: PromptRequest):
    """
    Generate a one-line explanation for the given prompt
    """
    try:
        # Construct the system prompt to ensure short responses
        system_prompt = "You are a concise AI assistant. Provide explanations in exactly 1-2 short sentences. Be clear and direct."
        full_prompt = f"{system_prompt}\n\nQuestion: {request.prompt}\n\nProvide a brief 1-2 sentence explanation:"
        
        logger.info(f"Generating explanation for: {request.prompt}")
        
        # Call Ollama API
        async with httpx.AsyncClient(timeout=60.0) as client:
            response = await client.post(
                f"{OLLAMA_HOST}/api/generate",
                json={
                    "model": OLLAMA_MODEL,
                    "prompt": full_prompt,
                    "stream": False,
                    "options": {
                        "temperature": 0.7,
                        "max_tokens": 100,
                    }
                }
            )
            
            if response.status_code != 200:
                logger.error(f"Ollama API error: {response.text}")
                raise HTTPException(
                    status_code=500,
                    detail=f"Ollama API error: {response.status_code}"
                )
            
            result = response.json()
            explanation = result.get("response", "").strip()
            
            # Clean up the response
            if not explanation:
                raise HTTPException(
                    status_code=500,
                    detail="Empty response from Ollama"
                )
            
            logger.info(f"Generated explanation: {explanation}")
            
            return ExplanationResponse(explanation=explanation)
            
    except httpx.TimeoutException:
        logger.error("Request to Ollama timed out")
        raise HTTPException(
            status_code=504,
            detail="Request to Ollama timed out"
        )
    except httpx.RequestError as e:
        logger.error(f"Error connecting to Ollama: {e}")
        raise HTTPException(
            status_code=503,
            detail=f"Could not connect to Ollama at {OLLAMA_HOST}"
        )
    except Exception as e:
        logger.error(f"Unexpected error: {e}")
        raise HTTPException(
            status_code=500,
            detail=f"An error occurred: {str(e)}"
        )

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
