from sqlalchemy import Column, Integer, String, Date
from database import Base

class Task(Base):
    __tablename__ = "tasks"

    id = Column(Integer, primary_key=True, index=True)
    title = Column(String, index=True)
    description = Column(String)
    due_date = Column(Date)
    status = Column(String)  # "To-Do", "In Progress", "Done"
    blocked_by = Column(Integer, nullable=True)  # ID of the task blocking this one
