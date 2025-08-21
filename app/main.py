# app/main.py
from fastapi import FastAPI
from pydantic import BaseModel
from typing import Dict, Any
import uvicorn

app = FastAPI(
    title="Local FastAPI Server",
    description="A basic FastAPI server managed by Terraform",
    version="1.0.0"
)

class Item(BaseModel):
    name: str
    description: str = None
    price: float
    tax: float = None

class MessageResponse(BaseModel):
    message: str
    status: str

# In-memory storage for demo
items_db: Dict[int, Item] = {}
item_counter = 0

@app.get("/")
async def root() -> MessageResponse:
    return MessageResponse(message="Hello from FastAPI managed by Terraform!", status="success")

@app.get("/health")
async def health_check() -> Dict[str, Any]:
    return {
        "status": "healthy",
        "service": "fastapi-server",
        "version": "1.0.0"
    }

@app.post("/items/", response_model=Dict[str, Any])
async def create_item(item: Item):
    global item_counter
    item_counter += 1
    items_db[item_counter] = item
    return {
        "id": item_counter,
        "item": item,
        "message": "Item created successfully"
    }

@app.get("/items/{item_id}")
async def read_item(item_id: int):
    if item_id not in items_db:
        return {"error": "Item not found"}
    return {
        "id": item_id,
        "item": items_db[item_id]
    }

@app.get("/items/")
async def list_items():
    return {
        "items": items_db,
        "count": len(items_db)
    }

@app.delete("/items/{item_id}")
async def delete_item(item_id: int):
    if item_id not in items_db:
        return {"error": "Item not found"}
    
    deleted_item = items_db.pop(item_id)
    return {
        "message": "Item deleted successfully",
        "deleted_item": deleted_item
    }

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
