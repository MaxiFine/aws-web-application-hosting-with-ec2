#!/bin/bash
set -euo pipefail
LOG_FILE="/var/log/user-data-setup.log"
echo "===== Starting EC2 setup =====" | sudo tee "$LOG_FILE"

# Disable Zsh history expansion (important for secrets containing !)
set +H

# 1️⃣ Update & install required packages
sudo apt update -y
sudo apt install -y python3 python3-pip snapd ufw curl jq unzip libpq-dev python3-dev

# 2️⃣ Install AWS CLI v2 (for Secrets Manager)
echo "Installing AWS CLI v2..." | sudo tee -a "$LOG_FILE"
curl -s "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -q awscliv2.zip
sudo ./aws/install
aws --version | sudo tee -a "$LOG_FILE"

# 3️⃣ Enable SSM Agent
sudo snap install amazon-ssm-agent --classic || true
sudo systemctl enable --now snap.amazon-ssm-agent.amazon-ssm-agent.service || true

# 4️⃣ Settings passed from Terraform
DB_ENDPOINT="${db_endpoint}"
DB_NAME="${db_name}"
DB_SECRET_ARN="${db_secret_arn}"
APP_PORT="${app_port}"

echo "DB_ENDPOINT=$DB_ENDPOINT" | sudo tee -a "$LOG_FILE"
echo "DB_SECRET_ARN=$DB_SECRET_ARN" | sudo tee -a "$LOG_FILE"

# 5️⃣ Retrieve DB credentials securely from AWS Secrets Manager
echo "Fetching database credentials from Secrets Manager..." | sudo tee -a "$LOG_FILE"
SECRET_JSON=$(aws secretsmanager get-secret-value --secret-id "$DB_SECRET_ARN" --query SecretString --output text || echo "{}")

DB_USER=$(echo "$SECRET_JSON" | jq -r '.username // empty')
DB_PASS=$(echo "$SECRET_JSON" | jq -r '.password // empty')

echo "DB_USER=$DB_USER" | sudo tee -a "$LOG_FILE"
echo "DB_PASS=$DB_PASS" | sudo tee -a "$LOG_FILE"

if [[ -z "$DB_USER" || -z "$DB_PASS" ]]; then
  echo "ERROR: Unable to retrieve DB credentials from Secrets Manager" | sudo tee -a "$LOG_FILE"
  exit 1
fi


echo "✅ Retrieved DB credentials" | sudo tee -a "$LOG_FILE"

# 6️⃣ Setup Flask App Directory
sudo mkdir -p /opt/app
cd /opt/app

# 7️⃣ Create .env file for Flask
sudo tee /opt/app/.env > /dev/null <<EOF
DB_HOST=$DB_ENDPOINT
DB_USER=$DB_USER
DB_PASS=$DB_PASS
DB_NAME=$DB_NAME
APP_PORT=$APP_PORT
EOF

# Secure .env file
sudo chmod 600 /opt/app/.env
sudo chown root:root /opt/app/.env

# 8️⃣ Create Flask Application
cat <<'APP' | sudo tee app.py
from flask import Flask, jsonify, request
import psycopg2, os
from dotenv import load_dotenv

# Load environment variables
load_dotenv("/opt/app/.env")

app = Flask(__name__)

DB_HOST = os.getenv("DB_HOST")
DB_USER = os.getenv("DB_USER")
DB_PASS = os.getenv("DB_PASS")
DB_NAME = os.getenv("DB_NAME")

def get_conn():
    return psycopg2.connect(
        host=DB_HOST,
        user=DB_USER,
        password=DB_PASS,
        dbname=DB_NAME,
        connect_timeout=5
    )

@app.route("/api/health")
def health():
    return jsonify({"status": "ok"})

@app.route("/api/items", methods=["GET"])
def get_items():
    try:
        conn = get_conn()
        cur = conn.cursor()
        cur.execute("CREATE TABLE IF NOT EXISTS items (id SERIAL PRIMARY KEY, name VARCHAR(255));")
        cur.execute("SELECT id, name FROM items ORDER BY id DESC LIMIT 10;")
        rows = cur.fetchall()
        cur.close()
        conn.close()
        return jsonify([{"id": r[0], "name": r[1]} for r in rows])
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route("/api/items", methods=["POST"])
def add_item():
    data = request.json
    try:
        conn = get_conn()
        cur = conn.cursor()
        cur.execute("CREATE TABLE IF NOT EXISTS items (id SERIAL PRIMARY KEY, name VARCHAR(255));")
        cur.execute("INSERT INTO items (name) VALUES (%s)", (data["name"],))
        conn.commit()
        cur.close()
        conn.close()
        return jsonify({"message": "Item added"}), 201
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == "__main__":
    port = int(os.getenv("APP_PORT", "8080"))
    app.run(host="0.0.0.0", port=port)
APP

# 9️⃣ Requirements
cat <<'REQ' | sudo tee requirements.txt
flask
psycopg2-binary
python-dotenv
REQ

# 🔟 Install dependencies
sudo pip3 install -r requirements.txt

# 1️⃣1️⃣ Test database connection before starting Flask
echo "Testing database connection..." | sudo tee -a "$LOG_FILE"
python3 - <<'PYCODE'
import psycopg2, os, sys
from dotenv import load_dotenv
load_dotenv("/opt/app/.env")
try:
    conn = psycopg2.connect(
        host=os.getenv("DB_HOST"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASS"),
        dbname=os.getenv("DB_NAME"),
        connect_timeout=5
    )
    conn.close()
    print("✅ Database connection successful.")
except Exception as e:
    print(f"❌ Database connection failed: {e}")
    sys.exit(1)
PYCODE

# 1️⃣2️⃣ Start Flask app
echo "Starting Flask application..." | sudo tee -a "$LOG_FILE"
sudo nohup python3 app.py > /opt/app/app.log 2>&1 &

# 1️⃣3️⃣ Configure firewall
sudo ufw --force enable || true
sudo ufw allow $APP_PORT/tcp || true
sudo ufw allow 443/tcp || true

echo "===== ✅ EC2 setup complete — Flask running on port 8080 =====" | sudo tee -a "$LOG_FILE"
