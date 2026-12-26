import os
from pathlib import Path

from sarvamai import SarvamAI

for line in Path(__file__).with_name(".env").read_text(encoding="utf-8-sig").splitlines():
    if line.startswith("SARVAM_API_KEY="):
        os.environ.setdefault("SARVAM_API_KEY", line.split("=", 1)[1].strip())

if not os.getenv("SARVAM_API_KEY"):
    raise SystemExit("Set SARVAM_API_KEY in .env first.")

client = SarvamAI(api_subscription_key=os.environ["SARVAM_API_KEY"])
reply = client.chat.completions(
    model="sarvam-105b-conversations",
    messages=[{"role": "user", "content": "Say hello in Telugu."}],
)
print(reply.choices[0].message.content)
