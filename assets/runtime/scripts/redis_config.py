"""Probe Redis and render the stock GitLab templates for authenticated or HA clients."""
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path


def secret(name, fallback=""):
    value = os.getenv(name, "")
    path = os.getenv(name + "_FILE")
    if path:
        if value:
            sys.exit(f"Specify only one of {name} and {name}_FILE")
        value = Path(path).read_text().rstrip("\n")
        if not value:
            sys.exit(f"Empty {name}_FILE")
    return value or fallback


def endpoint(host, port):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+", host) or not str(port).isdigit() or not 0 < int(port) <= 65535:
        sys.exit("Invalid Redis host or port")
    return dict(host=host, port=int(port))


def query(node, password, *args):
    env = os.environ.copy()
    if password:
        env["REDISCLI_AUTH"] = password
    result = subprocess.run(
        ["redis-cli", "--json", "-h", node["host"], "-p", str(node["port"]), *args],
        capture_output=True, env=env, timeout=3, check=True
    )
    return json.loads(result.stdout)


def wait_ready():
    deadline = time.monotonic() + 60
    while time.monotonic() < deadline:
        for node in sentinels or [server]:
            try:
                target = node
                if sentinels:
                    address = query(node, sentinel_password, "SENTINEL", "get-master-addr-by-name", host)
                    if not isinstance(address, list) or len(address) != 2:
                        continue
                    target = endpoint(*address)
                    if query(target, password, "ROLE")[0] != "master":
                        continue
                if query(target, password, "-n", db, "PING") == "PONG":
                    return
            except (subprocess.SubprocessError, ValueError, IndexError):
                continue
        time.sleep(1)
    sys.exit("No reachable Redis primary. Check credentials, group and endpoints.")


def credential_references(owner):
    credentials = {}
    if password:
        credentials["password"] = password
    if sentinels and sentinel_password:
        credentials["sentinel_password"] = sentinel_password
    if not credentials:
        return {}

    # The probe can read root-only Docker secrets. Rails workers and scheduled
    # backups run as git and may have no access to the original environment.
    helper = Path(__file__).resolve().with_name("redis_credentials.rb")
    result = subprocess.run(
        ["ruby", str(helper), str(owner)], input=json.dumps(credentials),
        text=True, stdout=subprocess.PIPE, check=True,
    )
    return json.loads(result.stdout)


def render(path, cable, references):
    template = path.read_text()
    marker = "  url: redis://{{REDIS_HOST}}:{{REDIS_PORT}}/{{REDIS_DB_NUMBER}}"
    if template.count(marker) != 1:
        sys.exit(f"Expected the stock Redis URL placeholder in {path}")
    options = {"url": f"redis://{host}:{server['port']}/{db}"}
    if sentinels:
        # Action Cable only symbolizes top-level keys. The Redis client also
        # accepts URI strings for Sentinel endpoints.
        options["sentinels"] = [
            "redis://{host}:{port}".format(**node) for node in sentinels
        ] if cable else sentinels
    # Literal YAML scalars must also be safe when Rails processes ERB.
    block = "\n".join(f"  {key}: {json.dumps(value)}" for key, value in options.items())
    block = block.replace("<", r"\u003c")
    for name, expression in references.items():
        block += f"\n  {name}: {expression}"
    path.chmod(0o600)
    path.write_text(template.replace(marker, block))


if __name__ == "__main__":
    enabled = os.getenv("REDIS_SENTINEL_ENABLED", "false")
    if enabled not in ("true", "false"):
        sys.exit("REDIS_SENTINEL_ENABLED must be true or false")
    password = secret("REDIS_PASSWORD")
    sentinel_password = secret("REDIS_SENTINEL_PASSWORD", password)
    host = os.getenv("REDIS_HOST", "")
    sentinels = []
    if enabled == "true":
        host = os.getenv("REDIS_SENTINEL_MASTER_NAME") or "mymaster"
        for address in os.getenv("REDIS_SENTINEL_HOSTS", "").split(","):
            name, _, port = address.strip().partition(":")
            sentinels.append(endpoint(name, port))
    server = endpoint(host, os.getenv("REDIS_PORT") or "6379")
    db = os.getenv("REDIS_DB_NUMBER") or "0"
    if not db.isdigit():
        sys.exit("Invalid REDIS_DB_NUMBER")
    wait_ready()
    resque, cable = map(Path, sys.argv[1:3])
    references = credential_references(resque.stat().st_uid)
    render(resque, False, references)
    render(cable, True, references)
