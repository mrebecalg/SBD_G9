import os
from pathlib import Path
from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parents[2]
ENV_PATH = BASE_DIR / ".env"
load_dotenv(dotenv_path=ENV_PATH)

DB_HOST: str = os.getenv("DB_HOST", "localhost")
DB_PORT: int = int(os.getenv("DB_PORT", "5432"))
DB_NAME: str = os.getenv("DB_NAME", "postgres")
DB_USER: str = os.getenv("DB_USER", "postgres")
DB_PASSWORD: str = os.getenv("DB_PASSWORD", "")
DB_SSLMODE: str = os.getenv("DB_SSLMODE", "require")

JWT_SECRET: str = os.getenv("JWT_SECRET", "cambia_esta_clave_secreta_en_local")
JWT_ALGORITHM: str = os.getenv("JWT_ALGORITHM", "HS256")
