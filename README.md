# Flodo Task Management App - Track A

This repository contains the implementation of the Flodo Take-Home Assignment (Task Management App). I chose **Track A: The Full-Stack Builder**, consisting of a Flutter frontend and a Python FastAPI backend with SQLite.

## Stretch Goal Implementation
I implemented **Stretch Goal 1: Debounced Autocomplete Search**.
- A custom `Debouncer` waits 300 ms after typing stops before filtering tasks.
- Matching text in the task titles highlights in yellow in the list view automatically!

## Features
- **CRUD Operations**: Create, read, update, delete tasks.
- **Simulated 2s Delay**: Task creation and update simulate a 2-second backend delay. The UI securely prevents double-taps by disabling the form and showing a loader.
- **Draft Persistence**: Task creation form is saved as a draft locally (via `SharedPreferences`) if navigated away or minimized, and loads on re-entering.
- **Blocked By UI Logic**: If Task B is blocked by Task A (which is not yet "Done"), Task B is visually distinct (greyed out) and locked from interaction.
- **Search & Filter**: Search by title (debounced with highlighting) and filter by Status.

## Project Structure
- `backend/`: FastAPI Python backend (`main.py`, `routers/tasks.py`, `models.py`). Contains SQLite integration.
- `frontend/`: Flutter Application (`lib/screens`, `lib/models`, `lib/services`, `lib/utils`).

## Setup Instructions

### 1. Build and Run the Backend
Ensure you have Python 3.9+ installed.
```bash
cd backend
python -m venv venv

# Activate venv (Windows)
.\venv\Scripts\activate

# Activate venv (Mac/Linux)
# source venv/bin/activate

pip install -r requirements.txt
uvicorn main:app --reload
```
The API will run on `http://127.0.0.1:8000`. You can test endpoints via Swagger UI at `http://127.0.0.1:8000/docs`.

### 2. Build and Run the Frontend
Ensure you have Flutter SDK installed (`flutter --version`).

```bash
cd frontend
flutter pub get
flutter run
```
*Note: Depending on your emulator or target OS, make sure it allows HTTP requests to `127.0.0.1`. The base URL in `api_service.dart` is set to `http://127.0.0.1:8000/tasks` by default.*

## AI Usage Guidelines Report
I leaned heavily on Gemini (Agentic AI) to bootstrap the code and architect the separation between the fast API backend and Flutter App.
- **Prompt Example**: "Implement a local storage system in Flutter using `SharedPreferences` to persist typed Draft text during form cancellation."
- **Helpful Code**: The AI was super helpful in quickly generating the `Api_Service.dart` HTTP integrations and managing the state logic within the custom debouncer.
- **Hallucination / Issue**: The AI initially wrote Git commands using incompatible bash syntax `&&` via PowerShell on Windows. This was manually corrected by utilizing `;` and PowerShell syntax error handling block `if($?)`.

---
Author: Nikhil
