import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


def save(path, content):
    with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=".", delete=False) as temporary:
        temporary.write(content)
    os.replace(temporary.name, path)


def dotenv(values):
    for value in values.values():
        if any(character in str(value) for character in ("\0", "\n", "\r")):
            raise ValueError("Los valores de configuración deben ocupar una línea")
    return "".join(f"{key}={value}\n" for key, value in values.items())


settings = json.loads(Path("settings.json").read_text(encoding="utf-8"))
command = [
    "aws", "ssm", "get-parameter",
    "--region", settings["region"],
    "--name", settings["parameter_name"],
    "--with-decryption", "--query", "Parameter.Value", "--output", "text",
]
for attempt in range(12):
    result = subprocess.run(command, capture_output=True, text=True, check=False)
    if result.returncode == 0:
        secrets = json.loads(result.stdout)
        break
    if attempt == 11:
        raise SystemExit("No se pudo leer la configuración protegida de AguaFix en SSM")
    time.sleep(5)

save(".env", dotenv({
    "DOCKER_USER": settings["docker_user"],
    "NOIP_HOSTNAME": settings["hostname"],
}))
save(".database.env", dotenv({
    "POSTGRES_USER": settings["db_user"],
    "POSTGRES_PASSWORD": secrets["DB_PASSWORD"],
    "POSTGRES_DB": settings["db_name"],
}))
save(".app.env", dotenv({
    "DB_HOST": "db",
    "DB_PORT": "5432",
    "DB_USER": settings["db_user"],
    "DB_PASSWORD": secrets["DB_PASSWORD"],
    "DB_NAME": settings["db_name"],
    "MAILER_SERVICE": settings["mailer_service"],
    "MAILER_USER": secrets["MAILER_USER"],
    "MAILER_TOKEN": secrets["MAILER_TOKEN"],
    "REPORTS_NOTIFICATION_EMAIL": secrets["REPORTS_NOTIFICATION_EMAIL"],
    "SESSION_SECRET": secrets["SESSION_SECRET"],
    "MUNICIPAL_USER_IDS": secrets["MUNICIPAL_USER_IDS"],
    "AWS_REGION": settings["region"],
    "AWS_S3_BUCKET": settings["bucket_name"],
    "AWS_S3_PRIVATE": "true",
    "PUBLIC_API_URL": f"https://{settings['hostname']}",
}))
save(".noip.json", json.dumps({
    "hostname": settings["hostname"],
    "user_agent": settings["noip_user_agent"],
    "username": secrets["NOIP_USERNAME"],
    "password": secrets["NOIP_PASSWORD"],
}))
