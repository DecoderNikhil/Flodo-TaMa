from pydantic import BaseModel, Field
from datetime import date
from typing import Optional

class TaskBase(BaseModel):
    title: str
    description: str
    due_date: date
    status: str = Field(pattern="^(To-Do|In Progress|Done)$")
    blocked_by: Optional[int] = None

class TaskCreate(TaskBase):
    pass

class TaskUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    due_date: Optional[date] = None
    status: Optional[str] = Field(None, pattern="^(To-Do|In Progress|Done)$")
    blocked_by: Optional[int] = None

class Task(TaskBase):
    id: int

    class Config:
        orm_mode = True
