from __future__ import annotations

import hashlib
import json
import os
import sqlite3
import uuid
from datetime import date, datetime, timedelta, timezone
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field

DB_PATH = os.getenv("NETT_DB_PATH", str(Path(__file__).with_name("nett.db")))
app = FastAPI(title="NETT API", version="1.0.0")


def db() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys=ON")
    return conn


def init_db() -> None:
    with db() as c:
        c.executescript("""
        CREATE TABLE IF NOT EXISTS records (
            id TEXT PRIMARY KEY, kind TEXT NOT NULL, payload TEXT NOT NULL,
            version INTEGER NOT NULL DEFAULT 1, deleted INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS operations (
            operation_id TEXT PRIMARY KEY, record_id TEXT NOT NULL, kind TEXT NOT NULL,
            payload TEXT NOT NULL, created_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS movements (
            id TEXT PRIMARY KEY, item_id TEXT NOT NULL, location TEXT NOT NULL,
            movement_type TEXT NOT NULL, quantity REAL NOT NULL, job_id TEXT,
            destination TEXT, reason TEXT, created_at TEXT NOT NULL
        );
        CREATE TABLE IF NOT EXISTS reservations (
            id TEXT PRIMARY KEY, item_id TEXT NOT NULL, job_id TEXT NOT NULL,
            quantity REAL NOT NULL, status TEXT NOT NULL DEFAULT 'active'
        );
        CREATE INDEX IF NOT EXISTS movements_item_location ON movements(item_id, location);
        """)


@app.on_event("startup")
def startup() -> None:
    init_db()


class RecordIn(BaseModel):
    id: str | None = None
    kind: str = Field(min_length=1)
    payload: dict[str, Any] = Field(default_factory=dict)
    version: int | None = None
    deleted: bool = False


class OperationIn(BaseModel):
    operation_id: str
    record_id: str
    kind: str
    payload: dict[str, Any] = Field(default_factory=dict)
    version: int | None = None


class MovementIn(BaseModel):
    item_id: str
    location: str
    movement_type: str
    quantity: float = Field(gt=0)
    job_id: str | None = None
    destination: str | None = None
    reason: str | None = None


class ReservationIn(BaseModel):
    item_id: str
    job_id: str
    quantity: float = Field(gt=0)


def now() -> str:
    return datetime.now(timezone.utc).isoformat()


def stable_alert_id(record_id: str, reminder_type: str) -> str:
    return hashlib.sha256(f"{record_id}:{reminder_type}".encode()).hexdigest()[:32]


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "service": "nett-api"}


@app.get("/api/records")
def list_records(kind: str | None = None, include_deleted: bool = False) -> list[dict[str, Any]]:
    query = "SELECT * FROM records WHERE 1=1"
    args: list[Any] = []
    if kind:
        query += " AND kind=?"; args.append(kind)
    if not include_deleted:
        query += " AND deleted=0"
    with db() as c:
        return [{**dict(r), "payload": json.loads(r["payload"])} for r in c.execute(query, args)]


@app.post("/api/records", status_code=201)
def upsert_record(record: RecordIn) -> dict[str, Any]:
    record_id = record.id or str(uuid.uuid4())
    timestamp = now()
    with db() as c:
        old = c.execute("SELECT version FROM records WHERE id=?", (record_id,)).fetchone()
        version = (old["version"] + 1) if old else (record.version or 1)
        c.execute("""INSERT INTO records(id,kind,payload,version,deleted,updated_at)
                     VALUES(?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET kind=excluded.kind,
                     payload=excluded.payload,version=excluded.version,deleted=excluded.deleted,
                     updated_at=excluded.updated_at""",
                  (record_id, record.kind, json.dumps(record.payload, ensure_ascii=False), version,
                   int(record.deleted), timestamp))
        return {"id": record_id, "kind": record.kind, "payload": record.payload,
                "version": version, "deleted": record.deleted, "updated_at": timestamp}


@app.post("/api/sync/push")
def push(operations: list[OperationIn]) -> dict[str, Any]:
    applied = 0; duplicates = 0; conflicts: list[dict[str, Any]] = []
    with db() as c:
        for op in operations:
            if c.execute("SELECT 1 FROM operations WHERE operation_id=?", (op.operation_id,)).fetchone():
                duplicates += 1; continue
            existing = c.execute("SELECT version,payload FROM records WHERE id=?", (op.record_id,)).fetchone()
            if existing and op.version is not None and op.version != existing["version"]:
                conflicts.append({"record_id": op.record_id, "local": op.payload,
                                  "server": json.loads(existing["payload"])})
                continue
            timestamp = now(); version = (existing["version"] + 1 if existing else 1)
            c.execute("INSERT OR REPLACE INTO records VALUES(?,?,?,?,?,?)", (op.record_id, op.kind,
                      json.dumps(op.payload, ensure_ascii=False), version, 0, timestamp))
            c.execute("INSERT INTO operations VALUES(?,?,?,?,?)", (op.operation_id, op.record_id,
                      op.kind, json.dumps(op.payload, ensure_ascii=False), timestamp)); applied += 1
    return {"applied": applied, "duplicates": duplicates, "conflicts": conflicts}


@app.get("/api/sync/pull")
def pull(since: str | None = None) -> dict[str, Any]:
    with db() as c:
        rows = c.execute("SELECT * FROM records WHERE (? IS NULL OR updated_at > ?) ORDER BY updated_at",
                         (since, since)).fetchall()
    changes = [{**dict(r), "payload": json.loads(r["payload"])} for r in rows]
    return {"cursor": now(), "changes": changes}


@app.post("/api/stock/movements", status_code=201)
def movement(m: MovementIn) -> dict[str, Any]:
    allowed = {"receipt", "issue", "return", "transfer", "count", "loss", "damage"}
    if m.movement_type not in allowed: raise HTTPException(400, "Type de mouvement invalide")
    if m.movement_type == "transfer" and not m.destination: raise HTTPException(400, "Destination requise")
    movement_id = str(uuid.uuid4())
    with db() as c:
        c.execute("INSERT INTO movements VALUES(?,?,?,?,?,?,?,?,?)", (movement_id, m.item_id, m.location,
                  m.movement_type, m.quantity, m.job_id, m.destination, m.reason, now()))
        if m.movement_type == "transfer":
            c.execute("INSERT INTO movements VALUES(?,?,?,?,?,?,?,?,?)", (str(uuid.uuid4()), m.item_id,
                      m.destination, "receipt", m.quantity, m.job_id, None, "Transfert", now()))
    return {"id": movement_id, **m.model_dump()}


@app.post("/api/stock/reservations", status_code=201)
def reserve(r: ReservationIn) -> dict[str, Any]:
    reservation_id = str(uuid.uuid4())
    with db() as c:
        c.execute("INSERT INTO reservations VALUES(?,?,?,?,?)", (reservation_id, r.item_id, r.job_id, r.quantity, "active"))
    return {"id": reservation_id, **r.model_dump(), "status": "active"}


@app.get("/api/stock/{item_id}")
def stock(item_id: str) -> dict[str, Any]:
    with db() as c:
        rows = c.execute("SELECT location,movement_type,quantity FROM movements WHERE item_id=?", (item_id,)).fetchall()
        reservations = c.execute("SELECT COALESCE(SUM(quantity),0) q FROM reservations WHERE item_id=? AND status='active'", (item_id,)).fetchone()["q"]
    signs = {"receipt": 1, "return": 1, "count": 1, "issue": -1, "loss": -1, "damage": -1}
    balances: dict[str, float] = {}
    for row in rows: balances[row["location"]] = balances.get(row["location"], 0) + signs.get(row["movement_type"], 0) * row["quantity"]
    physical = sum(balances.values())
    return {"item_id": item_id, "by_location": balances, "physical": physical,
            "reserved": reservations, "available": physical - reservations,
            "needs_reconciliation": physical < 0}


@app.get("/api/alerts/{record_id}")
def alerts(record_id: str, expiry: date, notice_days: list[int] = [90, 60, 30, 7, 1]) -> list[dict[str, Any]]:
    today = date.today(); result = []
    for days in notice_days:
        due = expiry - timedelta(days=days)
        if due >= today:
            result.append({"id": stable_alert_id(record_id, f"expiry-{days}"), "record_id": record_id,
                           "reminder_type": f"expiry-{days}", "date": due.isoformat(), "at": "09:00", "timezone": "Africa/Algiers"})
    return result
