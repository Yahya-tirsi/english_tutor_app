# start.py
# Run this instead of uvicorn directly:
#   python start.py
#
# This ensures .env is loaded BEFORE any service module is imported.

import os
from dotenv import load_dotenv

# Load .env FIRST — before any other import touches os.getenv()
load_dotenv(override=True)

# Verify critical variables are present before starting
_missing = []
if not os.getenv("OPENAI_API_KEY"):
    _missing.append("OPENAI_API_KEY")
if not os.getenv("GOOGLE_APPLICATION_CREDENTIALS"):
    _missing.append("GOOGLE_APPLICATION_CREDENTIALS")

if _missing:
    print("\n❌  Missing required environment variables:")
    for var in _missing:
        print(f"    - {var}")
    print("\n👉  Open your .env file and fill in the missing values.\n")
    exit(1)

# Check serviceAccountKey.json exists
cred_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "")
if not os.path.exists(cred_path):
    print(f"\n❌  Firebase key file not found: {cred_path}")
    print("👉  Download it from Firebase Console → Project Settings → Service Accounts")
    print("    → Generate new private key → save as 'serviceAccountKey.json' in the backend folder.\n")
    exit(1)

print("✅  Environment loaded")
print(f"✅  OpenAI key found: sk-...{os.getenv('OPENAI_API_KEY', '')[-6:]}")
print(f"✅  Firebase key file found: {cred_path}")
print("\n🚀  Starting server on http://localhost:8000\n")

import uvicorn
uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)