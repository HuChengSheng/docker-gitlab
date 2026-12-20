"""Exercise the two GitLab Redis templates with the same ERB/YAML load order as Rails."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from unittest.mock import patch

runtime = Path(__file__).resolve().parents[1] / "assets/runtime"
sys.path.insert(0, str(runtime / "scripts"))
import redis_config


def check(directory, settings, expected_password, expected_sentinel=None):
    with patch.dict(os.environ, settings, clear=True):
        redis_config.password = redis_config.secret("REDIS_PASSWORD")
        redis_config.sentinel_password = redis_config.secret("REDIS_SENTINEL_PASSWORD", redis_config.password)
    redis_config.host = "cache"
    redis_config.server = redis_config.endpoint("cache", "6379")
    redis_config.db = "0"
    redis_config.sentinels = [] if expected_sentinel is None else [redis_config.endpoint("monitor", "26379")]
    refs = redis_config.credential_references(os.getuid())
    for name in ("resque.yml", "cable.yml"):
        target = directory / name
        shutil.copyfile(runtime / "config/gitlabhq" / name, target)
        redis_config.render(target, name == "cable.yml", refs)
        assert target.stat().st_mode & 0o777 == 0o600
        for value in (expected_password, expected_sentinel):
            if value:
                assert value not in target.read_text()
        evaluated = subprocess.check_output([
            "ruby", "-rerb", "-ryaml", "-rjson", "-e",
            'puts JSON.generate(YAML.safe_load(ERB.new(File.read(ARGV.first)).result).fetch("production"))',
            str(target),
        ], env={"PATH": os.environ["PATH"]})
        config = json.loads(evaluated)
        assert config["url"] == "redis://cache:6379/0"
        assert config.get("password") == expected_password
        assert config.get("sentinel_password") == expected_sentinel
        if expected_sentinel:
            expected = ["redis://monitor:26379"] if name == "cable.yml" else redis_config.sentinels
            assert config["sentinels"] == expected


with tempfile.TemporaryDirectory() as tmp:
    directory = Path(tmp)
    password = 'test: "quoted" <%= 123 %> # unicode-π'
    check(directory, {}, None)
    check(directory, {"REDIS_PASSWORD": password}, password)
    # Read the secret through a pipe so the test never creates a plaintext file.
    read_fd, write_fd = os.pipe()
    with os.fdopen(read_fd, "rb") as source:
        with os.fdopen(write_fd, "wb") as writer:
            writer.write((password + "\n").encode())
        check(directory, {"REDIS_PASSWORD_FILE": f"/proc/self/fd/{source.fileno()}"}, password, password)
    check(directory, {"REDIS_PASSWORD": password, "REDIS_SENTINEL_PASSWORD": "test-monitor"}, password, "test-monitor")
print("Redis and Sentinel credential rendering passed")
