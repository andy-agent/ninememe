"""
NeutralNet Main Entry Point
"""

import uvicorn
from api_gateway import app

if __name__ == "__main__":
    uvicorn.run(
        "api_gateway:app",
        host="0.0.0.0",
        port=8080,
        reload=True,
        log_level="info"
    )
