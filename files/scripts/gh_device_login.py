import json
import subprocess
import sys
import time
import urllib.parse
import urllib.request

CLIENT_ID = "178c6fc778ccc68e1d6a"  # mesmo OAuth app usado pelo GitHub CLI
SCOPE = "repo read:org gist workflow"
DEVICE_URL = "https://github.com/login/device"
TOKEN_URL = "https://github.com/login/oauth/access_token"
CODE_URL = "https://github.com/login/device/code"


def post(url, data):
    payload = urllib.parse.urlencode(data).encode()
    request = urllib.request.Request(
        url, data=payload, headers={"Accept": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def fail(message):
    print("ERRO:" + message, flush=True)
    sys.exit(1)


def main():
    try:
        start = post(CODE_URL, {"client_id": CLIENT_ID, "scope": SCOPE})
    except Exception as exc:
        fail("nao consegui iniciar o dispositivo: %s" % exc)

    if "user_code" not in start or "device_code" not in start:
        fail("resposta inesperada do GitHub: %s" % start)

    code = start["user_code"]
    device = start["device_code"]
    interval = int(start.get("interval", 5))
    expires = time.time() + int(start.get("expires_in", 900))

    print("CODE=" + code, flush=True)
    print("URL=" + DEVICE_URL, flush=True)

    while time.time() < expires:
        time.sleep(interval)
        try:
            result = post(
                TOKEN_URL,
                {
                    "client_id": CLIENT_ID,
                    "device_code": device,
                    "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
                },
            )
        except Exception:
            continue

        if "access_token" in result:
            token = result["access_token"]
            login = subprocess.run(
                [
                    "gh",
                    "auth",
                    "login",
                    "--hostname",
                    "github.com",
                    "--git-protocol",
                    "https",
                    "--with-token",
                ],
                input=token,
                text=True,
                capture_output=True,
            )
            if login.returncode != 0:
                fail("gh recusou o token: " + (login.stderr or "").strip())
            subprocess.run(
                ["gh", "auth", "setup-git"], capture_output=True, text=True
            )
            print("OK", flush=True)
            sys.exit(0)

        error = result.get("error", "")
        if error == "authorization_pending":
            continue
        if error == "slow_down":
            interval += 5
            continue
        fail(error or "erro desconhecido")

    fail("codigo expirado")


if __name__ == "__main__":
    main()
