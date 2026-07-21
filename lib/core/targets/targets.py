#!/usr/bin/env python3

import argparse
import csv
import fcntl
import hashlib
import json
import os
import re
import shutil
import socket
import sys
import tempfile
import time
import uuid
from datetime import datetime, timezone
from pathlib import Path


RESERVED_NAMES = {
    "help", "version", "plugins", "check", "list", "status", "start",
    "stop", "enter", "snap", "events", "timing", "init", "discover",
    "target", "engine", "quarantine", "release", "retire", "detach", "setup",
    "examples",
}
INDEX_HEADER = [
    "name_key", "name", "target_id", "lifecycle", "attachment_mode",
    "display_state", "engine", "native_id", "created_at", "updated_at",
]


class TargetError(Exception):
    pass


def utc_now():
    return datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")


def repo_root():
    return Path(__file__).resolve().parents[3]


def targets_dir():
    return Path(os.environ.get("CONTAIN_TARGETS_DIR", repo_root() / "data/targets/by-id"))


def registry_dir():
    return Path(os.environ.get("CONTAIN_TARGET_REGISTRY_DIR", repo_root() / "data/registry/targets"))


def lock_dir():
    return Path(os.environ.get("CONTAIN_TARGET_LOCK_DIR", repo_root() / "data/locks/targets"))


def discovery_dir():
    return Path(os.environ.get("CONTAIN_DISCOVERY_DIR", repo_root() / "data/registry/linux/discovery"))


def ensure_dirs():
    for path in (targets_dir(), registry_dir(), lock_dir()):
        path.mkdir(parents=True, exist_ok=True)


def json_bytes(value):
    return (json.dumps(value, indent=2, ensure_ascii=True) + "\n").encode("utf-8")


def write_bytes(path, content):
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("wb") as handle:
        handle.write(content)
    os.chmod(path, 0o600)


def sha256_bytes(content):
    return hashlib.sha256(content).hexdigest()


def read_json(path):
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


class RegistryLock:
    def __init__(self, timeout=5.0):
        ensure_dirs()
        self.path = lock_dir() / "registry.lock"
        self.handle = self.path.open("a+")
        deadline = time.monotonic() + timeout
        while True:
            try:
                fcntl.flock(self.handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    self.handle.close()
                    raise TargetError("target registry lock timed out")
                time.sleep(0.1)

    def close(self):
        fcntl.flock(self.handle.fileno(), fcntl.LOCK_UN)
        self.handle.close()

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        self.close()


def iter_records():
    root = targets_dir()
    if not root.exists():
        return
    for directory in sorted(root.iterdir()):
        if not directory.is_dir() or directory.name.startswith(".tmp-"):
            continue
        init_path = directory / "trunk/init.json"
        state_path = directory / "state/current.json"
        if not init_path.exists():
            continue
        try:
            init = read_json(init_path)
            state = read_json(state_path) if state_path.exists() else None
            yield {"directory": directory, "init_path": init_path,
                   "state_path": state_path, "init": init, "state": state}
        except (OSError, json.JSONDecodeError):
            continue


def resolve(name_or_id):
    key = name_or_id.casefold()
    for record in iter_records() or []:
        if record["init"]["target_id"].casefold() == key or record["init"]["name"].casefold() == key:
            return record
    return None


def validate_name(name):
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,62}", name or ""):
        raise TargetError("name must be 1-63 ASCII letters, numbers, dot, dash, or underscore")
    if name.casefold() in RESERVED_NAMES:
        raise TargetError(f"name '{name}' is reserved by the contain grammar")


def display_state(lifecycle, attachment):
    return f"attached_{attachment}" if lifecycle == "attached" else lifecycle


def discovery_evidence(engine, native_id):
    path = discovery_dir() / "targets.tsv"
    if not path.exists():
        return None
    with path.open("r", encoding="utf-8", newline="") as handle:
        rows = list(csv.DictReader(handle, delimiter="\t"))
    matches = [row for row in rows if row.get("engine", "").casefold() == engine.casefold()
               and row.get("target", "").casefold() == native_id.casefold()]
    return matches[-1] if matches else None


def validate_create(args):
    validate_name(args.name)
    if args.source_kind in {"discovered", "history", "import", "peer"} and not (args.engine and args.source):
        raise TargetError(f"source kind '{args.source_kind}' requires --engine and --source")
    if args.attachment == "old" and not (args.history_root or args.parent_node):
        raise TargetError("attachment 'old' requires --history-root or --parent-node")
    if args.level < 0:
        raise TargetError("level must be a non-negative integer")
    evidence = None
    if args.source_kind == "discovered":
        evidence = discovery_evidence(args.engine, args.source)
        if evidence is None:
            raise TargetError(f"no discovery evidence found for {args.engine}/{args.source}")
    return evidence


def print_plan(args):
    evidence = validate_create(args)
    print("contain target plan")
    print()
    print(f"  name:        {args.name}")
    print(f"  source:      {args.source_kind}")
    print(f"  engine:      {args.engine or '-'}")
    print(f"  native id:   {args.source or '-'}")
    print(f"  trust:       {args.trust}")
    print(f"  level:       {args.level}")
    print(f"  attachment:  {args.attachment}")
    print(f"  quarantine:  {str(args.quarantine is not None).lower()}")
    print("  retention:   trunk always; realization delete requires snapshot")
    print()
    return evidence


def build_manifest_set(args, evidence):
    target_id = str(uuid.uuid4())
    branch_id = str(uuid.uuid4()) if args.engine else None
    node_id = str(uuid.uuid4()) if args.engine else None
    now = utc_now()
    evidence_digest = None
    if evidence is not None:
        evidence_compact = json.dumps(evidence, sort_keys=True, separators=(",", ":")).encode("utf-8")
        evidence_digest = "sha256:" + sha256_bytes(evidence_compact)
    engine_attributes = {}
    if args.engine:
        engine_attributes[args.engine] = {
            "native_id": args.source,
            "version": evidence.get("version") if evidence else None,
        }

    recipe = {"schema": "contain.recipe.v1", "kind": "empty", "created_at": now}
    recipe_content = json_bytes(recipe)
    base_lifecycle = "attached" if args.engine and args.source else "detached"
    lifecycle = "quarantined" if args.quarantine is not None else base_lifecycle
    init = {
        "schema": "contain.target.v1",
        "target_id": target_id,
        "name": args.name,
        "created_at": now,
        "trunk": {
            "origin": args.origin,
            "trust": args.trust,
            "intent": {
                "containment_level": args.level,
                "protection": args.protection,
                "kernel_isolation": args.level >= 2,
                "hardware_isolation": args.level >= 3,
                "network_isolation": args.quarantine is not None,
                "gpu_access": False,
                "ram_isolation": args.level >= 3,
                "portable": True,
            },
            "source": {
                "kind": args.source_kind,
                "engine": args.engine,
                "native_id": args.source,
                "host": evidence.get("host") if evidence else None,
                "evidence": {"digest": evidence_digest, "record": evidence},
                "engine_attributes": engine_attributes,
            },
            "recipe": {
                "kind": "empty",
                "path": "trunk/recipe/recipe.json",
                "digest": "sha256:" + sha256_bytes(recipe_content),
            },
            "attachment": {
                "mode": args.attachment,
                "generation": 1 if args.attachment == "old" else 0,
                "branch_id": branch_id,
                "history_root_id": branch_id if args.attachment == "new" else args.history_root,
                "parent_node_id": args.parent_node,
            },
            "retention": {
                "retain_trunk": "always",
                "on_realization_delete": "require-snapshot",
            },
        },
    }
    state = {
        "schema": "contain.target-state.v1",
        "target_id": target_id,
        "lifecycle": lifecycle,
        "attachment_mode": args.attachment,
        "display_state": display_state(lifecycle, args.attachment),
        "current_engine": args.engine,
        "current_native_id": args.source,
        "current_branch_id": branch_id,
        "current_node_id": node_id,
        "updated_at": now,
        "quarantine": {
            "active": args.quarantine is not None,
            "reason": args.quarantine if args.quarantine is not None else None,
            "since": now if args.quarantine is not None else None,
            "previous_lifecycle": base_lifecycle if args.quarantine is not None else None,
        },
    }
    branch = None
    node = None
    if branch_id:
        branch = {
            "schema": "contain.target-branch.v1",
            "branch_id": branch_id,
            "target_id": target_id,
            "engine": args.engine,
            "history_root_id": branch_id if args.attachment == "new" else args.history_root,
            "created_at": now,
        }
        node = {
            "schema": "contain.target-node.v1",
            "node_id": node_id,
            "branch_id": branch_id,
            "target_id": target_id,
            "kind": "attachment",
            "attachment_mode": args.attachment,
            "parent_node_id": args.parent_node,
            "source_native_id": args.source,
            "created_at": now,
        }
    return target_id, init, state, recipe_content, branch, node


def rebuild_index():
    ensure_dirs()
    rows = []
    for record in iter_records() or []:
        hash_path = record["directory"] / "trunk/init.sha256"
        if not hash_path.exists():
            continue
        expected = hash_path.read_text(encoding="ascii").strip().split()[0].lower()
        actual = hashlib.sha256(record["init_path"].read_bytes()).hexdigest()
        if expected != actual:
            continue
        init, state = record["init"], record["state"]
        if state is None:
            continue
        rows.append({
            "name_key": init["name"].casefold(), "name": init["name"],
            "target_id": init["target_id"], "lifecycle": state["lifecycle"],
            "attachment_mode": state["attachment_mode"], "display_state": state["display_state"],
            "engine": state.get("current_engine") or "", "native_id": state.get("current_native_id") or "",
            "created_at": init["created_at"], "updated_at": state["updated_at"],
        })
    rows.sort(key=lambda row: row["name_key"])
    path = registry_dir() / "names.tsv"
    temp = path.with_suffix(f".tmp-{os.getpid()}")
    with temp.open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=INDEX_HEADER, delimiter="\t", lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    os.chmod(temp, 0o600)
    os.replace(temp, path)
    return rows


def create_target(args):
    evidence = validate_create(args)
    with RegistryLock():
        if resolve(args.name):
            raise TargetError(f"target name '{args.name}' already exists")
        target_id, init, state, recipe_content, branch, node = build_manifest_set(args, evidence)
        root = targets_dir()
        root.mkdir(parents=True, exist_ok=True)
        temp = Path(tempfile.mkdtemp(prefix=f".tmp-{target_id}-", dir=root))
        final = root / target_id
        try:
            init_content = json_bytes(init)
            write_bytes(temp / "trunk/recipe/recipe.json", recipe_content)
            write_bytes(temp / "trunk/init.json", init_content)
            write_bytes(temp / "trunk/init.sha256", f"{sha256_bytes(init_content)}  init.json\n".encode("ascii"))
            write_bytes(temp / "state/current.json", json_bytes(state))
            if branch is not None:
                branch_root = temp / "branches" / args.engine / branch["branch_id"]
                node_root = branch_root / "nodes" / node["node_id"]
                node_content = json_bytes(node)
                write_bytes(branch_root / "branch.json", json_bytes(branch))
                write_bytes(node_root / "node.json", node_content)
                write_bytes(node_root / "node.sha256", f"{sha256_bytes(node_content)}  node.json\n".encode("ascii"))
            os.rename(temp, final)
            rebuild_index()
        except Exception:
            if temp.exists():
                shutil.rmtree(temp, ignore_errors=True)
            raise
    print("contain target created")
    print()
    print(f"  name:          {init['name']}")
    print(f"  target id:     {target_id}")
    print(f"  display state: {state['display_state']}")
    print(f"  engine:        {state['current_engine'] or '-'}")


def check_record(name):
    record = resolve(name)
    if not record:
        return False, f"target '{name}' not found"
    hash_path = record["directory"] / "trunk/init.sha256"
    if not hash_path.exists():
        return False, "init.sha256 missing"
    expected = hash_path.read_text(encoding="ascii").strip().split()[0].lower()
    actual = hashlib.sha256(record["init_path"].read_bytes()).hexdigest()
    if expected != actual:
        return False, f"trunk hash mismatch: expected={expected} actual={actual}"
    if record["init"].get("schema") != "contain.target.v1":
        return False, f"unsupported trunk schema '{record['init'].get('schema')}'"
    if record["state"] and record["state"].get("target_id") != record["init"].get("target_id"):
        return False, "state target_id does not match trunk"
    branches = record["directory"] / "branches"
    if branches.exists():
        for node_path in branches.rglob("node.json"):
            node_hash_path = node_path.with_name("node.sha256")
            if not node_hash_path.exists():
                return False, f"node hash missing: {node_path}"
            node_expected = node_hash_path.read_text(encoding="ascii").strip().split()[0].lower()
            node_actual = hashlib.sha256(node_path.read_bytes()).hexdigest()
            if node_expected != node_actual:
                return False, f"node hash mismatch: {node_path}"
    return True, f"sha256:{actual}"


def print_status(name):
    record = resolve(name)
    if not record:
        raise TargetError(f"target '{name}' not found")
    init, state = record["init"], record["state"]
    print("contain target status")
    print()
    print(f"  name:          {init['name']}")
    print(f"  target id:     {init['target_id']}")
    print(f"  display state: {state['display_state']}")
    print(f"  lifecycle:     {state['lifecycle']}")
    print(f"  attachment:    {state['attachment_mode']}")
    print(f"  engine:        {state.get('current_engine') or '-'}")
    print(f"  native id:     {state.get('current_native_id') or '-'}")
    print(f"  trust:         {init['trunk']['trust']}")
    print(f"  quarantine:    {str(state['quarantine']['active']).lower()}")
    if state["quarantine"]["active"]:
        print(f"  reason:        {state['quarantine']['reason']}")
    print()


def list_targets():
    rows = rebuild_index()
    print("contain list target")
    print()
    if not rows:
        print("  no contained targets registered")
        print("  Run 'contain discover show' to inspect native targets available for adoption.")
        print()
        return
    print(f"  {'name':22} {'target id':38} {'state':16} {'engine':12} native id")
    print(f"  {'-' * 22:22} {'-' * 38:38} {'-' * 16:16} {'-' * 12:12} {'-' * 20}")
    for row in rows:
        print(f"  {row['name']:22} {row['target_id']:38} {row['display_state']:16} {row['engine']:12} {row['native_id']}")
    print()


def change_state(name, action, reason=""):
    with RegistryLock():
        record = resolve(name)
        if not record:
            raise TargetError(f"target '{name}' not found")
        valid, detail = check_record(name)
        if not valid:
            raise TargetError(f"target integrity failed: {detail}")
        state = record["state"]
        if state is None:
            raise TargetError(f"target '{name}' state is missing")
        now = utc_now()
        quarantine = state["quarantine"]
        if action == "quarantine":
            if state["lifecycle"] != "quarantined":
                quarantine["previous_lifecycle"] = state["lifecycle"]
            state["lifecycle"] = "quarantined"
            quarantine.update(active=True, reason=reason or "manual quarantine", since=now)
        elif action == "release":
            if state["lifecycle"] == "quarantined":
                state["lifecycle"] = quarantine.get("previous_lifecycle") or "detached"
                quarantine.update(active=False, reason=None, since=None, previous_lifecycle=None)
        elif action == "retire":
            state["lifecycle"] = "retired"
            quarantine.update(active=False, reason=None, since=None, previous_lifecycle=None)
        elif action == "detach":
            state["lifecycle"] = "detached"
            state["current_engine"] = None
            state["current_native_id"] = None
            quarantine.update(active=False, reason=None, since=None, previous_lifecycle=None)
        state["display_state"] = display_state(state["lifecycle"], state["attachment_mode"])
        state["updated_at"] = now
        temp = record["state_path"].with_suffix(f".tmp-{os.getpid()}")
        write_bytes(temp, json_bytes(state))
        os.replace(temp, record["state_path"])
        rebuild_index()
    print(f"contain target {action}")
    print()


def guard_backend_action(name, action):
    record = resolve(name)
    if not record:
        return 2
    if record["state"] and record["state"]["lifecycle"] == "quarantined":
        raise TargetError(
            f"logical target '{record['init']['name']}' is quarantined; "
            f"'{action}' is denied until release"
        )
    raise TargetError(
        f"logical target '{record['init']['name']}' backend routing is not enabled before Phase 7"
    )
    print(f"  name:          {record['init']['name']}")
    print(f"  target id:     {record['init']['target_id']}")
    print(f"  display state: {state['display_state']}")
    print()


def add_create_arguments(parser):
    parser.add_argument("name")
    parser.add_argument("--source-kind", choices=["empty", "template", "discovered", "history", "import", "peer"], default="empty")
    parser.add_argument("--engine")
    parser.add_argument("--source")
    parser.add_argument("--origin", choices=["local", "peer", "remote", "imported", "unknown"], default="local")
    parser.add_argument("--trust", choices=["trusted", "review-required", "untrusted", "unknown"], default="unknown")
    parser.add_argument("--level", type=int, default=2)
    parser.add_argument("--protection", choices=["required", "preferred", "off"], default="required")
    parser.add_argument("--attachment", choices=["new", "old"], default="new")
    parser.add_argument("--history-root")
    parser.add_argument("--parent-node")
    parser.add_argument("--quarantine", nargs="?", const="manual quarantine")


def build_parser():
    parser = argparse.ArgumentParser(add_help=False)
    sub = parser.add_subparsers(dest="command", required=True)
    for command in ("plan", "create"):
        child = sub.add_parser(command)
        add_create_arguments(child)
    sub.add_parser("list")
    for command in ("status", "check", "exists"):
        child = sub.add_parser(command)
        child.add_argument("name")
    state = sub.add_parser("state")
    state.add_argument("action", choices=["quarantine", "release", "retire", "detach"])
    state.add_argument("name")
    state.add_argument("reason", nargs="*")
    guard = sub.add_parser("guard")
    guard.add_argument("name")
    guard.add_argument("action")
    return parser


def main():
    os.umask(0o077)
    args = build_parser().parse_args()
    if args.command == "plan":
        print_plan(args)
    elif args.command == "create":
        create_target(args)
    elif args.command == "list":
        list_targets()
    elif args.command == "status":
        print_status(args.name)
    elif args.command == "check":
        valid, detail = check_record(args.name)
        print("contain target check")
        print()
        print(f"  target: {args.name}")
        print(f"  status: {'ok' if valid else 'failed'}")
        print(f"  detail: {detail}")
        print()
        if not valid:
            return 1
    elif args.command == "exists":
        return 0 if resolve(args.name) else 1
    elif args.command == "state":
        change_state(args.name, args.action, " ".join(args.reason))
    elif args.command == "guard":
        return guard_backend_action(args.name, args.action)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except TargetError as error:
        print(f"contain target: {error}", file=sys.stderr)
        sys.exit(1)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        print(f"contain target: {error}", file=sys.stderr)
        sys.exit(1)
