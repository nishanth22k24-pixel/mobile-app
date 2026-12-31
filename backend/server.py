"""SeatRight Backend API Server (Zero-dependency Python + SQLite).

Run:
    python backend/server.py
Default URL:
    http://127.0.0.1:8000
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import secrets
import sqlite3
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.parse import parse_qs, urlparse

BASE_DIR = Path(__file__).resolve().parent
DB_PATH = Path(os.environ.get("SEATRIGHT_DB", str(BASE_DIR / "seatright.db")))
HOST = os.environ.get("SEATRIGHT_HOST", "0.0.0.0")
PORT = int(os.environ.get("SEATRIGHT_PORT", "8000"))


def utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat()


def hash_password(password: str, salt: str | None = None) -> str:
    salt = salt or secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt.encode("utf-8"), 120_000)
    return f"{salt}${digest.hex()}"


def verify_password(password: str, stored: str) -> bool:
    try:
        salt, expected_hex = stored.split("$", 1)
    except ValueError:
        return False
    candidate = hash_password(password, salt).split("$", 1)[1]
    return secrets.compare_digest(candidate, expected_hex)


def get_conn() -> sqlite3.Connection:
    conn = sqlite3.connect(DB_PATH, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    return conn


def init_db() -> None:
    conn = get_conn()
    cur = conn.cursor()
    cur.executescript(
        """
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'parent',
            vehicle_model TEXT NOT NULL DEFAULT '',
            region TEXT NOT NULL DEFAULT 'United States',
            phone TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS sessions (
            token TEXT PRIMARY KEY,
            user_id INTEGER NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS otp_codes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            target TEXT NOT NULL,
            purpose TEXT NOT NULL,
            code_hash TEXT NOT NULL,
            expires_at TEXT NOT NULL,
            used INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS children (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            age_months INTEGER NOT NULL,
            weight_kg REAL NOT NULL,
            height_cm REAL NOT NULL,
            vehicle_model TEXT NOT NULL DEFAULT '',
            has_isofix INTEGER NOT NULL DEFAULT 1,
            seat_position TEXT NOT NULL DEFAULT 'Rear Center',
            notes TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS car_seats (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            brand TEXT NOT NULL,
            model TEXT NOT NULL,
            stage TEXT NOT NULL,
            min_age_months INTEGER NOT NULL,
            max_age_months INTEGER NOT NULL,
            min_weight_kg REAL NOT NULL,
            max_weight_kg REAL NOT NULL,
            min_height_cm REAL NOT NULL,
            max_height_cm REAL NOT NULL,
            isofix_compatible INTEGER NOT NULL DEFAULT 1,
            certification TEXT NOT NULL,
            safety_rating REAL NOT NULL,
            price_usd INTEGER NOT NULL,
            key_features TEXT NOT NULL,
            summary TEXT NOT NULL,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS recommendations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            child_id INTEGER,
            child_name TEXT NOT NULL,
            recommended_stage TEXT NOT NULL,
            rationale TEXT NOT NULL,
            seat_ids TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (child_id) REFERENCES children(id) ON DELETE SET NULL
        );

        CREATE TABLE IF NOT EXISTS installation_guides (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            stage TEXT NOT NULL,
            method TEXT NOT NULL,
            duration_minutes INTEGER NOT NULL,
            difficulty TEXT NOT NULL,
            summary TEXT NOT NULL,
            steps_json TEXT NOT NULL,
            warnings_json TEXT NOT NULL,
            created_at TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS guide_progress (
            user_id INTEGER NOT NULL,
            guide_id INTEGER NOT NULL,
            completed_steps_json TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            PRIMARY KEY (user_id, guide_id),
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY (guide_id) REFERENCES installation_guides(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS notifications (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            category TEXT NOT NULL,
            severity TEXT NOT NULL,
            is_read INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );

        CREATE TABLE IF NOT EXISTS regulations (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            region TEXT NOT NULL,
            standard_code TEXT NOT NULL,
            title TEXT NOT NULL,
            stage_rule TEXT NOT NULL,
            summary TEXT NOT NULL,
            rear_facing_min TEXT NOT NULL,
            booster_rule TEXT NOT NULL,
            effective_date TEXT NOT NULL,
            official_source TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS chat_messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            sender TEXT NOT NULL,
            content TEXT NOT NULL,
            topic TEXT NOT NULL DEFAULT 'general',
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
        );
        """
    )

    now = utc_now()
    # Safe column migrations for existing databases
    existing_cols = {r["name"] for r in cur.execute("PRAGMA table_info(users)").fetchall()}
    migrations = [
        ("address", "TEXT NOT NULL DEFAULT ''"),
        ("preferred_language", "TEXT NOT NULL DEFAULT 'English'"),
        ("photo_avatar", "TEXT NOT NULL DEFAULT 'initials'"),
        ("notif_recalls", "INTEGER NOT NULL DEFAULT 1"),
        ("notif_milestones", "INTEGER NOT NULL DEFAULT 1"),
        ("notif_tips", "INTEGER NOT NULL DEFAULT 1"),
        ("notif_regulations", "INTEGER NOT NULL DEFAULT 1"),
    ]
    for col, spec in migrations:
        if col not in existing_cols:
            cur.execute(f"ALTER TABLE users ADD COLUMN {col} {spec}")

    # Seed users if empty
    if cur.execute("SELECT COUNT(*) FROM users").fetchone()[0] == 0:
        cur.execute(
            """
            INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            ("Maya Patel", "parent@seatright.app", hash_password("Parent123!"), "parent", "Honda CR-V 2024", "United States", "+1-555-0142", now),
        )
        parent_id = cur.lastrowid
        cur.execute(
            """
            INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            ("Dr. Alex Rivera", "admin@seatright.app", hash_password("Admin123!"), "admin", "Toyota RAV4 Hybrid", "United States", "+1-555-0199", now),
        )
        cur.execute(
            """
            INSERT INTO children (user_id, name, age_months, weight_kg, height_cm, vehicle_model, has_isofix, seat_position, notes, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (parent_id, "Aarav", 14, 10.4, 78.0, "Honda CR-V 2024", 1, "Rear Center", "Prefers rear-facing recline angle 3", now, now),
        )
        cur.execute(
            """
            INSERT INTO children (user_id, name, age_months, weight_kg, height_cm, vehicle_model, has_isofix, seat_position, notes, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (parent_id, "Nora", 54, 17.8, 107.0, "Honda CR-V 2024", 1, "Rear Right", "Ready for high-back booster check", now, now),
        )

    # Seed car seats
    if cur.execute("SELECT COUNT(*) FROM car_seats").fetchone()[0] == 0:
        seats = [
            ("Graco", "SnugRide SnugLock 35", "Rear-Facing Infant", 0, 18, 1.8, 15.9, 43.0, 81.0, 1, "FMVSS 213", 4.8, 229,
             json.dumps(["One-second SnugLock", "Anti-rebound base", "Silent canopy", "No-rethread harness"]),
             "Lightweight infant carrier with effortless click-in base installation for newborns."),
            ("Cybex", "Cloud G Lux i-Size", "Rear-Facing Infant", 0, 24, 1.8, 15.0, 45.0, 87.0, 1, "UN R129 (i-Size)", 4.9, 399,
             json.dumps(["Ergonomic near-flat recline", "Linear side-impact protection", "Load leg base", "Breathable mesh"]),
             "Premium i-Size infant seat with advanced side-impact shielding and airflow channels."),
            ("Nuna", "Rava Convertible", "Convertible (Rear/Forward)", 0, 84, 2.3, 29.5, 45.0, 124.0, 1, "FMVSS 213", 4.9, 549,
             json.dumps(["Extended rear-facing to 22.6 kg", "Simply Secure doors", "10-position recline", "No flame retardants"]),
             "Extended rear-facing convertible engineered for effortless belt-path installation and comfort."),
            ("Britax", "One4Life ClickTight", "Convertible (Rear/Forward)", 0, 120, 2.3, 54.4, 48.0, 160.0, 1, "FMVSS 213", 4.8, 399,
             json.dumps(["ClickTight tensioner", "Steel frame", "15-position headrest", "10-year lifespan"]),
             "All-in-one seat with rock-solid ClickTight installation that grows from infant to booster."),
            ("Maxi-Cosi", "Pria Max All-in-One", "Forward-Facing Harness", 12, 108, 9.0, 45.0, 74.0, 145.0, 1, "FMVSS 213 / CMVSS", 4.7, 329,
             json.dumps(["Magnetic chest clip", "Out-of-the-way harness", "Side-impact Air Protect", "Washable cover"]),
             "Family-friendly harness seat designed to prevent twisted straps and speed up buckling."),
            ("Chicco", "KidFit Zip Air Plus", "High-Back Booster", 48, 144, 18.1, 45.4, 96.5, 145.0, 1, "FMVSS 213", 4.8, 169,
             json.dumps(["SuperCinch LATCH", "DuoZone side protection", "3D AirMesh backrest", "Converts to backless"]),
             "Top-rated booster with rigid shoulder belt guides and washable zip-off breathable fabrics."),
            ("BeSafe", "iZi Flex Fix i-Size", "High-Back Booster", 48, 144, 15.0, 36.0, 100.0, 150.0, 1, "UN R129 (i-Size)", 4.9, 319,
             json.dumps(["PAD+ chin & chest guard", "Slim side bumpers", "Lockable ISOfix arms", "Recline option"]),
             "i-Size booster allowing three seats across while keeping top-tier side impact geometry."),
            ("Graco", "TurboBooster LX Backless", "Backless Booster", 60, 144, 18.1, 54.4, 109.0, 145.0, 1, "FMVSS 213", 4.6, 59,
             json.dumps(["Integrated cup holder", "One-hand front latch", "Contoured cushion", "Travel lightweight"]),
             "Compact everyday backless booster for older kids who sit upright consistently throughout rides."),
        ]
        cur.executemany(
            """
            INSERT INTO car_seats (
                brand, model, stage, min_age_months, max_age_months,
                min_weight_kg, max_weight_kg, min_height_cm, max_height_cm,
                isofix_compatible, certification, safety_rating, price_usd,
                key_features, summary, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [(*s, now) for s in seats],
        )

    # Seed installation guides
    if cur.execute("SELECT COUNT(*) FROM installation_guides").fetchone()[0] == 0:
        guides = [
            ("Rear-Facing Infant Base (ISOFIX/LATCH)", "Rear-Facing Infant", "ISOFIX / LATCH", 8, "Easy",
             "Install a rear-facing carrier base securely using lower anchors with a verified angle check.",
             [
                 "Park on a level surface and check your vehicle manual for approved lower anchor positions.",
                 "Place the base rear-facing on the back seat and extend ISOFIX/LATCH connectors fully.",
                 "Click both connectors into the lower anchor bars until you hear an audible click and indicators turn green.",
                 "Apply firm downward pressure into the seat bight while tightening the strap or pushing in rigid arms.",
                 "Check the recline indicator bubble/line so the infant's airway stays open (30–45° angle).",
                 "Perform the 1-inch (2.5 cm) tug test at the belt path—side-to-side movement must stay under 1 inch."
             ],
             [
                 "Never place a rear-facing seat in front of an active passenger airbag.",
                 "Do not use both lower anchors and the seat belt together unless the manual explicitly permits it."
             ]),
            ("Convertible Seat — Extended Rear-Facing", "Convertible (Rear/Forward)", "Seat Belt + Lock-Off", 12, "Moderate",
             "Secure a convertible seat rear-facing using the vehicle lap-shoulder belt for maximum protection.",
             [
                 "Set the recline foot to the rear-facing position marked for your child's weight.",
                 "Route the vehicle belt cleanly through the blue-coded rear-facing belt path without twists.",
                 "Buckle the seat belt and press down firmly in the center of the seat shell.",
                 "Pull the shoulder belt slowly all the way out to engage the vehicle locking retractor (or engage the seat lock-off).",
                 "Feed slack back in until movement at the belt path is strictly under 1 inch (2.5 cm).",
                 "Verify harness straps emerge at or BELOW your child's shoulders and pass the pinch test."
             ],
             [
                 "Always check the seat's rear-facing weight and head-clearance limits before turning forward.",
                 "Avoid bulky winter coats underneath the harness—use a blanket over buckled straps instead."
             ]),
            ("Forward-Facing Harness + Top Tether", "Forward-Facing Harness", "ISOFIX + Top Tether", 10, "Moderate",
             "Install a forward-facing harnessed seat and anchor the top tether to sharply reduce head excursion.",
             [
                 "Adjust the seat shell to an upright forward-facing recline allowed by the label.",
                 "Route the lower anchors or lap-shoulder belt through the red/forward-facing belt path.",
                 "Locate the vehicle's dedicated top tether anchor behind the headrest or cargo floor.",
                 "Attach the top tether hook securely and tighten until slack is completely removed.",
                 "Check harness slot height: straps must sit at or ABOVE the child's shoulders.",
                 "Run the 1-inch tug test and position the chest clip level with the armpits."
             ],
             [
                 "Skipping the top tether increases forward head travel significantly in frontal collisions.",
                 "Verify the combined weight of child + seat does not exceed your vehicle's lower anchor limit (often 29.5 kg)."
             ]),
            ("High-Back Booster Belt-Fit Check", "High-Back Booster", "Vehicle 3-Point Belt", 5, "Easy",
             "Verify proper lap and shoulder belt routing so a maturing child rides safely on every trip.",
             [
                 "Position the booster flat against the vehicle seat back and clip LATCH anchors if equipped.",
                 "Adjust the headrest so the shoulder belt guide sits just above the child's shoulder.",
                 "Thread the shoulder belt through the red guide so it rests mid-collarbone, never the neck.",
                 "Place the lap belt low and flat across the upper thighs/hips, never across the soft abdomen.",
                 "Confirm the child can sit with back flush and knees bent comfortably over the seat edge."
             ],
             [
                 "Never use a booster seat with a lap-only seat belt.",
                 "Discourage tucking the shoulder belt under the arm or behind the back."
             ]),
        ]
        cur.executemany(
            """
            INSERT INTO installation_guides (
                title, stage, method, duration_minutes, difficulty, summary, steps_json, warnings_json, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            [(t, st, m, d, df, s, json.dumps(steps), json.dumps(warns), now) for t, st, m, d, df, s, steps, warns in guides],
        )

    # Seed regulations
    if cur.execute("SELECT COUNT(*) FROM regulations").fetchone()[0] == 0:
        regs = [
            ("United States", "FMVSS 213 / 213a", "Federal Child Restraint Standard", "Rear-facing recommended until max limit; booster until 145 cm",
             "Requires dynamic frontal and updated side-impact crash testing for all child restraint systems sold in the U.S.",
             "At least age 2 (longer until seat limit)", "Height ≥ 145 cm (4 ft 9 in) for 5-step adult belt fit", "2025-06-30", "NHTSA / eCFR 49 CFR 571.213"),
            ("European Union", "UN R129 (i-Size)", "Height-Based Side-Impact Standard", "Height-classified from 40 cm to 150 cm with mandatory side impact",
             "Replaces weight-based R44 with height-based sizing, mandatory rear-facing until 15 months, and ISOFIX compatibility.",
             "Mandatory until 15 months (76 cm+)", "High-back booster required up to 135–150 cm depending on country", "2024-09-01", "UNECE Regulation No. 129"),
            ("India", "AIS-145 / CMVR Rule 138", "Automotive Child Restraint Guidance", "Children under 4 yrs on two-wheelers & rear seats encouraged in CRS",
             "Aligns Indian passenger vehicle safety standards with UN R44/R129-grade ISOFIX anchorage requirements for new cars.",
             "Recommended rear-facing up to 15–24 months", "CRS / booster advised until 135 cm or age 12", "2024-01-01", "MoRTH / ARAI"),
            ("Canada", "CMVSS 213 / 213.1", "Canadian Motor Vehicle Safety Standards", "Mandatory National Safety Mark (NSM) & top tether usage",
             "Requires Canadian-certified seats with bilingual labels, stricter inverted crash tests, and mandatory top tether hardware.",
             "At least 10 kg & age 1 (recommended to max rear limit)", "Typically 145 cm or age 9+ per province", "2024-05-01", "Transport Canada"),
            ("Australia", "AS/NZS 1754", "Child Restraint Systems Standard", "Mandatory top tether for rear & forward-facing seats",
             "One of the world's strictest standards requiring upper tether anchorages and rear-facing minimum age compliance.",
             "Mandatory rear-facing until 6 months (recommended 2+ yrs)", "Booster required until age 7–10 / 145 cm", "2024-03-15", "Standards Australia / RACV"),
        ]
        cur.executemany(
            """
            INSERT INTO regulations (
                region, standard_code, title, stage_rule, summary,
                rear_facing_min, booster_rule, effective_date, official_source
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            regs,
        )

    # Seed notifications
    if cur.execute("SELECT COUNT(*) FROM notifications").fetchone()[0] == 0:
        notifs = [
            (None, "Safety Recall Check Complete", "No active recalls match your saved Honda CR-V 2024 child-seat profiles.", "Recall", "info", 0, now),
            (None, "Summer Cabin Heat Reminder", "Vehicle interiors can rise 11°C in 10 minutes. Always check the back seat before locking.", "Safety Tip", "warning", 0, now),
            (None, "Milestone Ready: Nora (54 months)", "At 107 cm, verify shoulder belt routing and high-back booster headrest height.", "Milestone", "success", 0, now),
            (None, "FMVSS 213a Side-Impact Update", "New side-impact testing rules are live. Explore updated standards in Safety Regulations.", "Regulation", "info", 0, now),
        ]
        cur.executemany(
            """
            INSERT INTO notifications (user_id, title, body, category, severity, is_read, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            """,
            notifs,
        )

    conn.commit()
    conn.close()


def classify_stage(age_months: int, weight_kg: float, height_cm: float) -> tuple[str, str]:
    if age_months < 15 or (weight_kg < 10 and height_cm < 78):
        return (
            "Rear-Facing Infant",
            "Child is under 15 months or compact enough for an infant carrier / extended rear-facing seat, protecting the head, neck, and spine.",
        )
    if age_months < 30 or (weight_kg < 16 and height_cm < 95):
        return (
            "Convertible (Rear/Forward)",
            "Extended rear-facing inside a convertible seat offers up to 5× better head-neck protection until reaching the seat's rear-facing height or weight limit.",
        )
    if age_months < 54 or weight_kg < 18 or height_cm < 102:
        return (
            "Forward-Facing Harness",
            "A 5-point forward-facing harness with an anchored top tether keeps your child properly restrained until they outgrow the harness height or weight limit.",
        )
    if height_cm < 125 or age_months < 84:
        return (
            "High-Back Booster",
            "A high-back booster positions the vehicle shoulder belt across the collarbone and the lap belt low on the upper thighs while adding side-impact head support.",
        )
    if height_cm < 145:
        return (
            "Backless Booster",
            "A backless booster raises the child so the vehicle's 3-point seat belt passes the 5-step adult fit test across thighs and collarbone.",
        )
    return (
        "High-Back Booster",
        "Your child is approaching adult seat-belt fit (145 cm). Keep checking the 5-step fit test before transitioning off a booster.",
    )


def build_recommendations(conn: sqlite3.Connection, age_months: int, weight_kg: float, height_cm: float, has_isofix: bool) -> dict[str, Any]:
    stage, rationale = classify_stage(age_months, weight_kg, height_cm)
    rows = conn.execute("SELECT * FROM car_seats ORDER BY safety_rating DESC").fetchall()
    scored: list[tuple[int, dict[str, Any]]] = []
    for row in rows:
        seat = dict(row)
        seat["isofix_compatible"] = bool(seat["isofix_compatible"])
        seat["key_features"] = json.loads(seat["key_features"])
        score = 50
        if seat["stage"] == stage:
            score += 35
        elif stage == "Rear-Facing Infant" and seat["stage"] == "Convertible (Rear/Forward)":
            score += 22
        elif stage == "High-Back Booster" and seat["stage"] == "Backless Booster":
            score += 12
        if seat["min_weight_kg"] <= weight_kg <= seat["max_weight_kg"]:
            score += 10
        if seat["min_height_cm"] <= height_cm <= seat["max_height_cm"]:
            score += 10
        if seat["min_age_months"] <= age_months <= seat["max_age_months"]:
            score += 6
        if has_isofix and seat["isofix_compatible"]:
            score += 4
        seat["match_score"] = min(score, 99)
        scored.append((seat["match_score"], seat))

    scored.sort(key=lambda item: (item[0], item[1]["safety_rating"]), reverse=True)
    top_seats = [item[1] for item in scored[:4]]
    return {"recommended_stage": stage, "rationale": rationale, "seats": top_seats}


def generate_ai_reply(message: str, child_context: dict[str, Any] | None) -> tuple[str, str]:
    q = message.lower()
    ctx = ""
    if child_context:
        stage, _ = classify_stage(
            int(child_context["age_months"]),
            float(child_context["weight_kg"]),
            float(child_context["height_cm"]),
        )
        ctx = (
            f"\n\nFor {child_context['name']} ({child_context['age_months']} mo, "
            f"{child_context['weight_kg']} kg, {child_context['height_cm']} cm), "
            f"the best-fit stage is **{stage}**."
        )

    if any(k in q for k in ("rear", "turn", "forward", "flip", "face")):
        return (
            "Keep your child rear-facing as long as possible—until they reach the **maximum height or weight limit** "
            "printed on your car seat (not just a birthday milestone). Rear-facing spreads crash forces across the shell "
            "and protects a young child's developing head, neck, and spine. Check that the child's head has at least "
            "2.5 cm (1 inch) of shell above it before switching." + ctx,
            "orientation",
        )
    if any(k in q for k in ("isofix", "latch", "belt", "anchor", "tight", "wiggle", "install")):
        return (
            "Choose **either** ISOFIX/LATCH lower anchors **or** the vehicle seat belt (never both unless your manual explicitly allows it). "
            "Press firmly into the seat bight while tightening, then run the **1-inch test** at the belt path: the seat should move "
            "no more than 2.5 cm (1 inch) side-to-side or front-to-back. Always attach the **top tether** for forward-facing seats." + ctx,
            "installation",
        )
    if any(k in q for k in ("chest", "clip", "harness", "pinch", "strap", "tighten")):
        return (
            "Follow these three harness checks on every ride:\n"
            "1. **Slot height:** At or **below** shoulders when rear-facing; at or **above** shoulders when forward-facing.\n"
            "2. **Pinch test:** At the collarbone, you should **not** be able to pinch any slack in the webbing.\n"
            "3. **Chest clip:** Positioned squarely at **armpit level**—never over the stomach or neck." + ctx,
            "harness",
        )
    if any(k in q for k in ("coat", "jacket", "winter", "cold", "blanket")):
        return (
            "Avoid bulky winter coats or snowsuits underneath the harness—padding compresses in a crash and leaves dangerous slack. "
            "Instead, dress your child in thin snug layers, buckle the harness tightly, then drape a blanket or place their coat "
            "backward over their arms outside the straps.",
            "seasonal",
        )
    if any(k in q for k in ("booster", "5-step", "five step", "seat belt fit")):
        return (
            "A child is ready to leave a booster only when they pass all **5 steps** (typically around 145 cm / 4'9\"):\n"
            "• Back sits flat against the vehicle seat back.\n"
            "• Knees bend naturally over the seat edge.\n"
            "• Lap belt rests low across the upper thighs.\n"
            "• Shoulder belt crosses the center of the collarbone.\n"
            "• Child stays seated properly for the entire trip." + ctx,
            "booster",
        )
    if any(k in q for k in ("recall", "expire", "expiry", "used", "second")):
        return (
            "Always check the **manufacture date and expiration label** molded on the bottom/back of the seat (most expire in 6–10 years). "
            "Register your seat with the manufacturer for recall notices, and avoid secondhand seats with an unknown crash history or missing labels.",
            "recall",
        )
    if any(k in q for k in ("law", "regulation", "legal", "r129", "fmvss", "i-size", "india", "ais")):
        return (
            "Safety standards vary by region:\n"
            "• **US (FMVSS 213 / 213a):** Adds updated side-impact crash testing.\n"
            "• **EU (UN R129 / i-Size):** Height-based sizing & mandatory rear-facing to 15 months.\n"
            "• **India (AIS-145 / CMVR 138):** Encourages ISOFIX-ready rear restraints for children under 135 cm.\n"
            "Open the **Regulations** tab for full regional rules and effective dates.",
            "regulations",
        )
    return (
        "I'm your **SeatRight AI Safety Assistant**. I can help with:\n"
        "• Rear-facing vs. forward-facing timing\n"
        "• ISOFIX/LATCH and seat-belt installation checks\n"
        "• Chest clip & pinch-test harness verification\n"
        "• Winter coat safety, recalls, expiration dates, and regional regulations\n\n"
        "Ask a specific question about your seat or child profile!" + ctx,
        "general",
    )


def serialize_user(row: sqlite3.Row) -> dict[str, Any]:
    keys = row.keys()
    return {
        "id": row["id"],
        "name": row["name"],
        "email": row["email"],
        "role": row["role"],
        "vehicle_model": row["vehicle_model"],
        "region": row["region"],
        "phone": row["phone"],
        "address": row["address"] if "address" in keys else "",
        "preferred_language": row["preferred_language"] if "preferred_language" in keys else "English",
        "photo_avatar": row["photo_avatar"] if "photo_avatar" in keys else "initials",
        "notif_recalls": bool(row["notif_recalls"]) if "notif_recalls" in keys else True,
        "notif_milestones": bool(row["notif_milestones"]) if "notif_milestones" in keys else True,
        "notif_tips": bool(row["notif_tips"]) if "notif_tips" in keys else True,
        "notif_regulations": bool(row["notif_regulations"]) if "notif_regulations" in keys else True,
        "created_at": row["created_at"],
    }


def serialize_child(row: sqlite3.Row) -> dict[str, Any]:
    d = dict(row)
    d["has_isofix"] = bool(d["has_isofix"])
    stage, _ = classify_stage(int(d["age_months"]), float(d["weight_kg"]), float(d["height_cm"]))
    d["recommended_stage"] = stage
    return d


class SeatRightHandler(BaseHTTPRequestHandler):
    server_version = "SeatRightAPI/1.0"

    def _send_json(self, status: int, payload: Any) -> None:
        raw = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
        self.end_headers()
        self.wfile.write(raw)

    def _read_json(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0") or 0)
        if length <= 0:
            return {}
        raw = self.rfile.read(length).decode("utf-8")
        return json.loads(raw) if raw.strip() else {}

    def _auth_user(self, conn: sqlite3.Connection) -> sqlite3.Row | None:
        auth = self.headers.get("Authorization", "")
        if not auth.startswith("Bearer "):
            return None
        token = auth[7:].strip()
        if not token:
            return None
        return conn.execute(
            """
            SELECT u.* FROM users u
            JOIN sessions s ON s.user_id = u.id
            WHERE s.token = ?
            """,
            (token,),
        ).fetchone()

    def _require_user(self, conn: sqlite3.Connection) -> sqlite3.Row | None:
        user = self._auth_user(conn)
        if not user:
            self._send_json(401, {"error": "Authentication required"})
            return None
        return user

    def _require_admin(self, conn: sqlite3.Connection) -> sqlite3.Row | None:
        user = self._require_user(conn)
        if not user:
            return None
        if user["role"] != "admin":
            self._send_json(403, {"error": "Admin access required"})
            return None
        return user

    def log_message(self, format: str, *args: Any) -> None:
        return  # Keep console clean

    def do_OPTIONS(self) -> None:
        self._send_json(204, {})

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        qs = parse_qs(parsed.query)
        conn = get_conn()
        try:
            if path == "/api/health":
                self._send_json(200, {"status": "ok", "service": "SeatRight API", "database": DB_PATH.name, "time": utc_now()})
                return

            if path == "/api/auth/me":
                user = self._require_user(conn)
                if not user:
                    return
                self._send_json(200, {"user": serialize_user(user)})
                return

            if path == "/api/children":
                user = self._require_user(conn)
                if not user:
                    return
                rows = conn.execute("SELECT * FROM children WHERE user_id = ? ORDER BY id DESC", (user["id"],)).fetchall()
                self._send_json(200, {"children": [serialize_child(r) for r in rows]})
                return

            if path == "/api/seats":
                stage = (qs.get("stage", [""])[0] or "").strip()
                query = (qs.get("q", [""])[0] or "").strip().lower()
                rows = conn.execute("SELECT * FROM car_seats ORDER BY safety_rating DESC").fetchall()
                seats = []
                for r in rows:
                    s = dict(r)
                    s["isofix_compatible"] = bool(s["isofix_compatible"])
                    s["key_features"] = json.loads(s["key_features"])
                    if stage and stage.lower() != "all" and s["stage"] != stage:
                        continue
                    if query and query not in f"{s['brand']} {s['model']} {s['stage']} {s['certification']}".lower():
                        continue
                    seats.append(s)
                self._send_json(200, {"seats": seats})
                return

            if path == "/api/recommendations":
                user = self._require_user(conn)
                if not user:
                    return
                rows = conn.execute("SELECT * FROM recommendations WHERE user_id = ? ORDER BY id DESC LIMIT 20", (user["id"],)).fetchall()
                items = []
                for r in rows:
                    d = dict(r)
                    d["seat_ids"] = json.loads(d["seat_ids"])
                    items.append(d)
                self._send_json(200, {"recommendations": items})
                return

            if path == "/api/guides":
                user = self._auth_user(conn)
                progress_map: dict[int, list[int]] = {}
                if user:
                    for pr in conn.execute("SELECT guide_id, completed_steps_json FROM guide_progress WHERE user_id = ?", (user["id"],)).fetchall():
                        progress_map[int(pr["guide_id"])] = json.loads(pr["completed_steps_json"])
                rows = conn.execute("SELECT * FROM installation_guides ORDER BY id ASC").fetchall()
                guides = []
                for r in rows:
                    g = dict(r)
                    g["steps"] = json.loads(g.pop("steps_json"))
                    g["warnings"] = json.loads(g.pop("warnings_json"))
                    g["completed_steps"] = progress_map.get(int(g["id"]), [])
                    guides.append(g)
                self._send_json(200, {"guides": guides})
                return

            if path == "/api/notifications":
                user = self._auth_user(conn)
                if user:
                    rows = conn.execute(
                        "SELECT * FROM notifications WHERE user_id IS NULL OR user_id = ? ORDER BY id DESC",
                        (user["id"],),
                    ).fetchall()
                else:
                    rows = conn.execute("SELECT * FROM notifications WHERE user_id IS NULL ORDER BY id DESC").fetchall()
                items = []
                for r in rows:
                    d = dict(r)
                    d["is_read"] = bool(d["is_read"])
                    items.append(d)
                self._send_json(200, {"notifications": items})
                return

            if path == "/api/regulations":
                region = (qs.get("region", [""])[0] or "").strip()
                rows = conn.execute("SELECT * FROM regulations ORDER BY id ASC").fetchall()
                regs = [dict(r) for r in rows if not region or region.lower() == "all" or r["region"].lower() == region.lower()]
                self._send_json(200, {"regulations": regs})
                return

            if path == "/api/ai/messages":
                user = self._require_user(conn)
                if not user:
                    return
                rows = conn.execute("SELECT * FROM chat_messages WHERE user_id = ? ORDER BY id ASC", (user["id"],)).fetchall()
                self._send_json(200, {"messages": [dict(r) for r in rows]})
                return

            if path == "/api/admin/overview":
                admin = self._require_admin(conn)
                if not admin:
                    return
                stage_rows = conn.execute("SELECT stage, COUNT(*) AS cnt FROM car_seats GROUP BY stage").fetchall()
                self._send_json(
                    200,
                    {
                        "metrics": {
                            "users": conn.execute("SELECT COUNT(*) FROM users").fetchone()[0],
                            "children": conn.execute("SELECT COUNT(*) FROM children").fetchone()[0],
                            "seats": conn.execute("SELECT COUNT(*) FROM car_seats").fetchone()[0],
                            "guides": conn.execute("SELECT COUNT(*) FROM installation_guides").fetchone()[0],
                            "regulations": conn.execute("SELECT COUNT(*) FROM regulations").fetchone()[0],
                            "recommendations": conn.execute("SELECT COUNT(*) FROM recommendations").fetchone()[0],
                            "notifications": conn.execute("SELECT COUNT(*) FROM notifications").fetchone()[0],
                            "ai_messages": conn.execute("SELECT COUNT(*) FROM chat_messages").fetchone()[0],
                        },
                        "seat_stages": {r["stage"]: r["cnt"] for r in stage_rows},
                    },
                )
                return

            if path == "/api/admin/users":
                admin = self._require_admin(conn)
                if not admin:
                    return
                rows = conn.execute("SELECT * FROM users ORDER BY id DESC").fetchall()
                self._send_json(200, {"users": [serialize_user(r) for r in rows]})
                return

            self._send_json(404, {"error": f"Route not found: {path}"})
        finally:
            conn.close()

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        conn = get_conn()
        try:
            body = self._read_json()

            if path == "/api/auth/register":
                name = str(body.get("name", "")).strip()
                email = str(body.get("email", "")).strip().lower()
                password = str(body.get("password", ""))
                if not name or "@" not in email or len(password) < 6:
                    self._send_json(400, {"error": "Provide a valid name, email, and 6+ character password."})
                    return
                if conn.execute("SELECT 1 FROM users WHERE email = ?", (email,)).fetchone():
                    self._send_json(409, {"error": "An account with this email already exists."})
                    return
                now = utc_now()
                cur = conn.execute(
                    """
                    INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
                    VALUES (?, ?, ?, 'parent', ?, ?, ?, ?)
                    """,
                    (
                        name,
                        email,
                        hash_password(password),
                        str(body.get("vehicle_model", "")).strip(),
                        str(body.get("region", "United States")).strip(),
                        str(body.get("phone", "")).strip(),
                        now,
                    ),
                )
                user_id = cur.lastrowid
                token = secrets.token_urlsafe(32)
                conn.execute("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)", (token, user_id, now))
                conn.commit()
                user = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
                self._send_json(201, {"token": token, "user": serialize_user(user)})
                return

            if path == "/api/auth/login":
                email = str(body.get("email", "")).strip().lower()
                password = str(body.get("password", ""))
                user = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
                if not user or not verify_password(password, user["password_hash"]):
                    self._send_json(401, {"error": "Invalid email or password."})
                    return
                token = secrets.token_urlsafe(32)
                conn.execute("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)", (token, user["id"], utc_now()))
                conn.commit()
                self._send_json(200, {"token": token, "user": serialize_user(user)})
                return

            if path == "/api/auth/logout":
                auth = self.headers.get("Authorization", "")
                if auth.startswith("Bearer "):
                    conn.execute("DELETE FROM sessions WHERE token = ?", (auth[7:].strip(),))
                    conn.commit()
                self._send_json(200, {"ok": True})
                return

            if path == "/api/auth/oauth":
                provider = str(body.get("provider", "google")).strip().lower()
                if provider not in ("google", "apple"):
                    self._send_json(400, {"error": "Unsupported OAuth provider."})
                    return
                default_email = f"{provider}.parent@seatright.app"
                email = str(body.get("email", default_email)).strip().lower() or default_email
                default_name = "Google Parent" if provider == "google" else "Apple Parent"
                name = str(body.get("name", default_name)).strip() or default_name
                now = utc_now()
                user = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
                if not user:
                    cur = conn.execute(
                        """
                        INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
                        VALUES (?, ?, ?, 'parent', ?, ?, '', ?)
                        """,
                        (name, email, hash_password(secrets.token_urlsafe(24)), "", "United States", now),
                    )
                    user = conn.execute("SELECT * FROM users WHERE id = ?", (cur.lastrowid,)).fetchone()
                token = secrets.token_urlsafe(32)
                conn.execute("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)", (token, user["id"], now))
                conn.commit()
                self._send_json(200, {"token": token, "provider": provider, "user": serialize_user(user)})
                return

            if path == "/api/auth/otp/send":
                phone = re.sub(r"[^0-9+]", "", str(body.get("phone", "")).strip())
                if len(re.sub(r"\D", "", phone)) < 7:
                    self._send_json(400, {"error": "Enter a valid phone number (at least 7 digits)."})
                    return
                code = f"{secrets.randbelow(900000) + 100000}"
                now_dt = datetime.now(timezone.utc).replace(microsecond=0)
                expires_at = (now_dt + timedelta(minutes=10)).isoformat()
                conn.execute("UPDATE otp_codes SET used = 1 WHERE target = ? AND purpose = 'phone_otp' AND used = 0", (phone,))
                conn.execute(
                    "INSERT INTO otp_codes (target, purpose, code_hash, expires_at, used, created_at) VALUES (?, 'phone_otp', ?, ?, 0, ?)",
                    (phone, hash_password(code), expires_at, now_dt.isoformat()),
                )
                conn.commit()
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "phone": phone,
                        "expires_in_minutes": 10,
                        "demo_otp": code,
                        "message": f"Verification code sent to {phone}.",
                    },
                )
                return

            if path == "/api/auth/otp/verify":
                phone = re.sub(r"[^0-9+]", "", str(body.get("phone", "")).strip())
                code = str(body.get("code", "")).strip()
                name = str(body.get("name", "")).strip() or "SeatRight Parent"
                if not re.fullmatch(r"\d{6}", code):
                    self._send_json(400, {"error": "Enter the 6-digit verification code."})
                    return
                row = conn.execute(
                    """
                    SELECT * FROM otp_codes
                    WHERE target = ? AND purpose = 'phone_otp' AND used = 0
                    ORDER BY id DESC LIMIT 1
                    """,
                    (phone,),
                ).fetchone()
                if not row or row["expires_at"] < utc_now() or not verify_password(code, row["code_hash"]):
                    self._send_json(401, {"error": "Invalid or expired OTP code."})
                    return
                conn.execute("UPDATE otp_codes SET used = 1 WHERE id = ?", (row["id"],))
                user = conn.execute("SELECT * FROM users WHERE phone = ?", (phone,)).fetchone()
                now = utc_now()
                if not user:
                    digits = re.sub(r"\D", "", phone)
                    email = f"phone_{digits}@seatright.app"
                    existing_email = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
                    if existing_email:
                        user = existing_email
                    else:
                        cur = conn.execute(
                            """
                            INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
                            VALUES (?, ?, ?, 'parent', '', 'United States', ?, ?)
                            """,
                            (name, email, hash_password(secrets.token_urlsafe(24)), phone, now),
                        )
                        user = conn.execute("SELECT * FROM users WHERE id = ?", (cur.lastrowid,)).fetchone()
                token = secrets.token_urlsafe(32)
                conn.execute("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)", (token, user["id"], now))
                conn.commit()
                self._send_json(200, {"token": token, "user": serialize_user(user)})
                return

            if path == "/api/auth/forgot-password":
                email = str(body.get("email", "")).strip().lower()
                if "@" not in email:
                    self._send_json(400, {"error": "Enter a valid email address."})
                    return
                user = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
                if not user:
                    self._send_json(404, {"error": "No account found for that email address."})
                    return
                code = f"{secrets.randbelow(900000) + 100000}"
                now_dt = datetime.now(timezone.utc).replace(microsecond=0)
                expires_at = (now_dt + timedelta(minutes=15)).isoformat()
                conn.execute("UPDATE otp_codes SET used = 1 WHERE target = ? AND purpose = 'password_reset' AND used = 0", (email,))
                conn.execute(
                    "INSERT INTO otp_codes (target, purpose, code_hash, expires_at, used, created_at) VALUES (?, 'password_reset', ?, ?, 0, ?)",
                    (email, hash_password(code), expires_at, now_dt.isoformat()),
                )
                conn.commit()
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "email": email,
                        "expires_in_minutes": 15,
                        "demo_reset_code": code,
                        "message": f"Password reset code generated for {email}.",
                    },
                )
                return

            if path == "/api/auth/reset-password":
                email = str(body.get("email", "")).strip().lower()
                code = str(body.get("code", "")).strip()
                new_password = str(body.get("new_password", ""))
                if "@" not in email or not re.fullmatch(r"\d{6}", code) or len(new_password) < 8:
                    self._send_json(400, {"error": "Provide a valid email, 6-digit code, and 8+ character password."})
                    return
                user = conn.execute("SELECT * FROM users WHERE email = ?", (email,)).fetchone()
                if not user:
                    self._send_json(404, {"error": "Account not found."})
                    return
                row = conn.execute(
                    """
                    SELECT * FROM otp_codes
                    WHERE target = ? AND purpose = 'password_reset' AND used = 0
                    ORDER BY id DESC LIMIT 1
                    """,
                    (email,),
                ).fetchone()
                if not row or row["expires_at"] < utc_now() or not verify_password(code, row["code_hash"]):
                    self._send_json(401, {"error": "Invalid or expired reset code."})
                    return
                conn.execute("UPDATE otp_codes SET used = 1 WHERE id = ?", (row["id"],))
                conn.execute("UPDATE users SET password_hash = ? WHERE id = ?", (hash_password(new_password), user["id"]))
                # Revoke existing sessions for security
                conn.execute("DELETE FROM sessions WHERE user_id = ?", (user["id"],))
                conn.commit()
                self._send_json(200, {"ok": True, "message": "Password reset successfully. Please sign in."})
                return

            if path == "/api/auth/guest":
                now = utc_now()
                guest_email = f"guest_{secrets.token_hex(4)}@seatright.app"
                cur = conn.execute(
                    """
                    INSERT INTO users (name, email, password_hash, role, vehicle_model, region, phone, created_at)
                    VALUES ('Guest Parent', ?, ?, 'guest', '', 'United States', '', ?)
                    """,
                    (guest_email, hash_password(secrets.token_urlsafe(24)), now),
                )
                user_id = cur.lastrowid
                token = secrets.token_urlsafe(32)
                conn.execute("INSERT INTO sessions (token, user_id, created_at) VALUES (?, ?, ?)", (token, user_id, now))
                conn.commit()
                user = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
                self._send_json(201, {"token": token, "user": serialize_user(user)})
                return

            if path == "/api/children":
                user = self._require_user(conn)
                if not user:
                    return
                name = str(body.get("name", "")).strip()
                age_months = int(body.get("age_months", 0))
                weight_kg = float(body.get("weight_kg", 0))
                height_cm = float(body.get("height_cm", 0))
                if not name or age_months < 0 or weight_kg <= 0 or height_cm <= 0:
                    self._send_json(400, {"error": "Enter valid child name, age, weight, and height."})
                    return
                now = utc_now()
                cur = conn.execute(
                    """
                    INSERT INTO children (
                        user_id, name, age_months, weight_kg, height_cm,
                        vehicle_model, has_isofix, seat_position, notes, created_at, updated_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        user["id"],
                        name,
                        age_months,
                        weight_kg,
                        height_cm,
                        str(body.get("vehicle_model", user["vehicle_model"])).strip(),
                        1 if body.get("has_isofix", True) else 0,
                        str(body.get("seat_position", "Rear Center")).strip(),
                        str(body.get("notes", "")).strip(),
                        now,
                        now,
                    ),
                )
                conn.commit()
                row = conn.execute("SELECT * FROM children WHERE id = ?", (cur.lastrowid,)).fetchone()
                self._send_json(201, {"child": serialize_child(row)})
                return

            if path == "/api/recommendations":
                user = self._require_user(conn)
                if not user:
                    return
                child_id = body.get("child_id")
                child_name = str(body.get("child_name", "Child")).strip() or "Child"
                if child_id is not None:
                    child = conn.execute("SELECT * FROM children WHERE id = ? AND user_id = ?", (int(child_id), user["id"])).fetchone()
                    if not child:
                        self._send_json(404, {"error": "Child profile not found"})
                        return
                    age_months = int(child["age_months"])
                    weight_kg = float(child["weight_kg"])
                    height_cm = float(child["height_cm"])
                    has_isofix = bool(child["has_isofix"])
                    child_name = child["name"]
                else:
                    age_months = int(body.get("age_months", 12))
                    weight_kg = float(body.get("weight_kg", 10.0))
                    height_cm = float(body.get("height_cm", 75.0))
                    has_isofix = bool(body.get("has_isofix", True))

                rec = build_recommendations(conn, age_months, weight_kg, height_cm, has_isofix)
                cur = conn.execute(
                    """
                    INSERT INTO recommendations (user_id, child_id, child_name, recommended_stage, rationale, seat_ids, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        user["id"],
                        int(child_id) if child_id is not None else None,
                        child_name,
                        rec["recommended_stage"],
                        rec["rationale"],
                        json.dumps([s["id"] for s in rec["seats"]]),
                        utc_now(),
                    ),
                )
                conn.commit()
                self._send_json(201, {"id": cur.lastrowid, "child_name": child_name, **rec})
                return

            guide_match = re.fullmatch(r"/api/guides/(\d+)/progress", path)
            if guide_match:
                user = self._require_user(conn)
                if not user:
                    return
                guide_id = int(guide_match.group(1))
                steps = [int(i) for i in body.get("completed_steps", [])]
                conn.execute(
                    """
                    INSERT INTO guide_progress (user_id, guide_id, completed_steps_json, updated_at)
                    VALUES (?, ?, ?, ?)
                    ON CONFLICT(user_id, guide_id) DO UPDATE SET
                        completed_steps_json = excluded.completed_steps_json,
                        updated_at = excluded.updated_at
                    """,
                    (user["id"], guide_id, json.dumps(sorted(set(steps))), utc_now()),
                )
                conn.commit()
                self._send_json(200, {"guide_id": guide_id, "completed_steps": sorted(set(steps))})
                return

            notif_match = re.fullmatch(r"/api/notifications/(\d+)/read", path)
            if notif_match:
                conn.execute("UPDATE notifications SET is_read = 1 WHERE id = ?", (int(notif_match.group(1)),))
                conn.commit()
                self._send_json(200, {"ok": True})
                return

            if path == "/api/notifications/read-all":
                user = self._auth_user(conn)
                if user:
                    conn.execute("UPDATE notifications SET is_read = 1 WHERE user_id IS NULL OR user_id = ?", (user["id"],))
                else:
                    conn.execute("UPDATE notifications SET is_read = 1 WHERE user_id IS NULL")
                conn.commit()
                self._send_json(200, {"ok": True})
                return

            if path == "/api/ai/chat":
                user = self._require_user(conn)
                if not user:
                    return
                message = str(body.get("message", "")).strip()
                if not message:
                    self._send_json(400, {"error": "Message cannot be empty."})
                    return
                child_ctx = None
                child_id = body.get("child_id")
                if child_id is not None:
                    row = conn.execute("SELECT * FROM children WHERE id = ? AND user_id = ?", (int(child_id), user["id"])).fetchone()
                    child_ctx = dict(row) if row else None
                now = utc_now()
                conn.execute(
                    "INSERT INTO chat_messages (user_id, sender, content, topic, created_at) VALUES (?, 'user', ?, 'question', ?)",
                    (user["id"], message, now),
                )
                reply, topic = generate_ai_reply(message, child_ctx)
                cur = conn.execute(
                    "INSERT INTO chat_messages (user_id, sender, content, topic, created_at) VALUES (?, 'assistant', ?, ?, ?)",
                    (user["id"], reply, topic, utc_now()),
                )
                conn.commit()
                self._send_json(201, {"id": cur.lastrowid, "reply": reply, "topic": topic, "created_at": utc_now()})
                return

            if path == "/api/admin/seats":
                admin = self._require_admin(conn)
                if not admin:
                    return
                features = body.get("key_features", [])
                if isinstance(features, str):
                    features = [f.strip() for f in features.split(",") if f.strip()]
                cur = conn.execute(
                    """
                    INSERT INTO car_seats (
                        brand, model, stage, min_age_months, max_age_months,
                        min_weight_kg, max_weight_kg, min_height_cm, max_height_cm,
                        isofix_compatible, certification, safety_rating, price_usd,
                        key_features, summary, created_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        str(body.get("brand", "")).strip(),
                        str(body.get("model", "")).strip(),
                        str(body.get("stage", "Convertible (Rear/Forward)")).strip(),
                        int(body.get("min_age_months", 0)),
                        int(body.get("max_age_months", 96)),
                        float(body.get("min_weight_kg", 2.0)),
                        float(body.get("max_weight_kg", 30.0)),
                        float(body.get("min_height_cm", 45.0)),
                        float(body.get("max_height_cm", 125.0)),
                        1 if body.get("isofix_compatible", True) else 0,
                        str(body.get("certification", "FMVSS 213")).strip(),
                        float(body.get("safety_rating", 4.7)),
                        int(body.get("price_usd", 299)),
                        json.dumps(features),
                        str(body.get("summary", "")).strip(),
                        utc_now(),
                    ),
                )
                conn.commit()
                self._send_json(201, {"id": cur.lastrowid})
                return

            if path == "/api/admin/notifications":
                admin = self._require_admin(conn)
                if not admin:
                    return
                title = str(body.get("title", "")).strip()
                msg_body = str(body.get("body", "")).strip()
                if not title or not msg_body:
                    self._send_json(400, {"error": "Title and message body are required."})
                    return
                cur = conn.execute(
                    """
                    INSERT INTO notifications (user_id, title, body, category, severity, is_read, created_at)
                    VALUES (NULL, ?, ?, ?, ?, 0, ?)
                    """,
                    (title, msg_body, str(body.get("category", "Recall")), str(body.get("severity", "warning")), utc_now()),
                )
                conn.commit()
                self._send_json(201, {"id": cur.lastrowid})
                return

            if path == "/api/admin/regulations":
                admin = self._require_admin(conn)
                if not admin:
                    return
                cur = conn.execute(
                    """
                    INSERT INTO regulations (
                        region, standard_code, title, stage_rule, summary,
                        rear_facing_min, booster_rule, effective_date, official_source
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        str(body.get("region", "")).strip(),
                        str(body.get("standard_code", "")).strip(),
                        str(body.get("title", "")).strip(),
                        str(body.get("stage_rule", "")).strip(),
                        str(body.get("summary", "")).strip(),
                        str(body.get("rear_facing_min", "")).strip(),
                        str(body.get("booster_rule", "")).strip(),
                        str(body.get("effective_date", utc_now()[:10])).strip(),
                        str(body.get("official_source", "")).strip(),
                    ),
                )
                conn.commit()
                self._send_json(201, {"id": cur.lastrowid})
                return

            self._send_json(404, {"error": f"Route not found: {path}"})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})
        finally:
            conn.close()

    def do_PUT(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        conn = get_conn()
        try:
            body = self._read_json()

            if path == "/api/auth/profile":
                user = self._require_user(conn)
                if not user:
                    return
                new_name = str(body.get("name", user["name"])).strip()
                new_email = str(body.get("email", user["email"])).strip().lower()
                if not new_name or "@" not in new_email:
                    self._send_json(400, {"error": "Provide a valid name and email address."})
                    return
                if new_email != user["email"]:
                    dup = conn.execute("SELECT 1 FROM users WHERE email = ? AND id != ?", (new_email, user["id"])).fetchone()
                    if dup:
                        self._send_json(409, {"error": "That email address is already in use."})
                        return
                conn.execute(
                    """
                    UPDATE users
                    SET name = ?, email = ?, vehicle_model = ?, region = ?, phone = ?,
                        address = ?, preferred_language = ?, photo_avatar = ?,
                        notif_recalls = ?, notif_milestones = ?, notif_tips = ?, notif_regulations = ?
                    WHERE id = ?
                    """,
                    (
                        new_name,
                        new_email,
                        str(body.get("vehicle_model", user["vehicle_model"])).strip(),
                        str(body.get("region", user["region"])).strip(),
                        str(body.get("phone", user["phone"])).strip(),
                        str(body.get("address", user["address"] if "address" in user.keys() else "")).strip(),
                        str(body.get("preferred_language", user["preferred_language"] if "preferred_language" in user.keys() else "English")).strip(),
                        str(body.get("photo_avatar", user["photo_avatar"] if "photo_avatar" in user.keys() else "initials")).strip(),
                        1 if body.get("notif_recalls", True) else 0,
                        1 if body.get("notif_milestones", True) else 0,
                        1 if body.get("notif_tips", True) else 0,
                        1 if body.get("notif_regulations", True) else 0,
                        user["id"],
                    ),
                )
                conn.commit()
                updated = conn.execute("SELECT * FROM users WHERE id = ?", (user["id"],)).fetchone()
                self._send_json(200, {"user": serialize_user(updated)})
                return

            child_match = re.fullmatch(r"/api/children/(\d+)", path)
            if child_match:
                user = self._require_user(conn)
                if not user:
                    return
                child_id = int(child_match.group(1))
                existing = conn.execute("SELECT * FROM children WHERE id = ? AND user_id = ?", (child_id, user["id"])).fetchone()
                if not existing:
                    self._send_json(404, {"error": "Child profile not found"})
                    return
                conn.execute(
                    """
                    UPDATE children
                    SET name = ?, age_months = ?, weight_kg = ?, height_cm = ?,
                        vehicle_model = ?, has_isofix = ?, seat_position = ?, notes = ?, updated_at = ?
                    WHERE id = ? AND user_id = ?
                    """,
                    (
                        str(body.get("name", existing["name"])).strip(),
                        int(body.get("age_months", existing["age_months"])),
                        float(body.get("weight_kg", existing["weight_kg"])),
                        float(body.get("height_cm", existing["height_cm"])),
                        str(body.get("vehicle_model", existing["vehicle_model"])).strip(),
                        1 if body.get("has_isofix", bool(existing["has_isofix"])) else 0,
                        str(body.get("seat_position", existing["seat_position"])).strip(),
                        str(body.get("notes", existing["notes"])).strip(),
                        utc_now(),
                        child_id,
                        user["id"],
                    ),
                )
                conn.commit()
                updated = conn.execute("SELECT * FROM children WHERE id = ?", (child_id,)).fetchone()
                self._send_json(200, {"child": serialize_child(updated)})
                return

            self._send_json(404, {"error": f"Route not found: {path}"})
        finally:
            conn.close()

    def do_DELETE(self) -> None:
        parsed = urlparse(self.path)
        path = parsed.path.rstrip("/") or "/"
        conn = get_conn()
        try:
            if path == "/api/auth/account":
                user = self._require_user(conn)
                if not user:
                    return
                conn.execute("DELETE FROM users WHERE id = ?", (user["id"],))
                conn.commit()
                self._send_json(200, {"ok": True, "message": "Account permanently deleted."})
                return

            child_match = re.fullmatch(r"/api/children/(\d+)", path)
            if child_match:
                user = self._require_user(conn)
                if not user:
                    return
                conn.execute("DELETE FROM children WHERE id = ? AND user_id = ?", (int(child_match.group(1)), user["id"]))
                conn.commit()
                self._send_json(200, {"ok": True})
                return

            if path == "/api/ai/messages":
                user = self._require_user(conn)
                if not user:
                    return
                conn.execute("DELETE FROM chat_messages WHERE user_id = ?", (user["id"],))
                conn.commit()
                self._send_json(200, {"ok": True})
                return

            seat_match = re.fullmatch(r"/api/admin/seats/(\d+)", path)
            if seat_match:
                admin = self._require_admin(conn)
                if not admin:
                    return
                conn.execute("DELETE FROM car_seats WHERE id = ?", (int(seat_match.group(1)),))
                conn.commit()
                self._send_json(200, {"ok": True})
                return

            self._send_json(404, {"error": f"Route not found: {path}"})
        finally:
            conn.close()


def main() -> None:
    init_db()
    server = ThreadingHTTPServer((HOST, PORT), SeatRightHandler)
    print(f"SeatRight API listening on http://127.0.0.1:{PORT} (DB: {DB_PATH})")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
