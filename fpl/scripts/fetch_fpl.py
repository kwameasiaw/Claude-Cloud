#!/usr/bin/env python3
"""Build fpl/data/fpl.js for the season hub.

  python3 fpl/scripts/fetch_fpl.py --team 1234567      # live data from the FPL API
  python3 fpl/scripts/fetch_fpl.py --sample            # marked sample data

The page reads window.FPL from data/fpl.js, so it also works opened from disk.
"""
import argparse, json, os, random, sys, time, urllib.request
from datetime import datetime, timedelta, timezone

API = "https://fantasy.premierleague.com/api/"
OUT = os.path.join(os.path.dirname(__file__), "..", "data", "fpl.js")
POS = {1: "GKP", 2: "DEF", 3: "MID", 4: "FWD"}
CHIP_NAMES = {"wildcard": "Wildcard", "freehit": "Free Hit", "bboost": "Bench Boost", "3xc": "Triple Captain", "manager": "Assistant Manager"}


def get(path):
    req = urllib.request.Request(API + path, headers={"User-Agent": "Mozilla/5.0 (season-hub)"})
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.load(r)
        except Exception as e:  # FPL rate-limits bursts; back off and retry
            if attempt == 3:
                raise
            time.sleep(2 ** attempt)


def fdr_ticker(fixtures, teams, start_gw, n=6):
    out = []
    for t in teams:
        row = []
        for gw in range(start_gw, start_gw + n):
            games = []
            for f in fixtures:
                if f.get("event") != gw:
                    continue
                if f["team_h"] == t["id"]:
                    games.append({"opp": teams_by_id(teams)[f["team_a"]]["short_name"], "home": True, "fdr": f["team_h_difficulty"]})
                elif f["team_a"] == t["id"]:
                    games.append({"opp": teams_by_id(teams)[f["team_h"]]["short_name"], "home": False, "fdr": f["team_a_difficulty"]})
            row.append({"gw": gw, "games": games})
        out.append({"team": t["name"], "short": t["short_name"], "next": row})
    return out


_tb = {}
def teams_by_id(teams):
    if not _tb:
        _tb.update({t["id"]: t for t in teams})
    return _tb


def free_transfers(history, chips_used):
    """Estimate banked free transfers (FPL only exposes this to the logged-in owner)."""
    wc_fh = {c["event"] for c in chips_used if c["name"] in ("wildcard", "freehit")}
    ft = 0
    for i, h in enumerate(history):
        gw = h["event"]
        if i == 0:
            ft = 1  # GW1 squad is free; one FT accrues for GW2
            continue
        if gw in wc_fh:
            continue  # chip week: FTs are kept, not spent
        ft = max(0, ft - h["event_transfers"]) if h["event_transfers_cost"] == 0 else 0
        ft = min(5, ft + 1)
    return max(1, ft)


def live(team_id):
    boot = get("bootstrap-static/")
    teams = boot["teams"]
    tb = teams_by_id(teams)
    els = {e["id"]: e for e in boot["elements"]}
    events = boot["events"]
    cur = next((e for e in events if e["is_current"]), events[0])
    nxt = next((e for e in events if e["is_next"]), None)
    entry = get(f"entry/{team_id}/")
    hist = get(f"entry/{team_id}/history/")
    picks = get(f"entry/{team_id}/event/{cur['id']}/picks/")
    fixtures = get("fixtures/?future=1")
    start_gw = nxt["id"] if nxt else cur["id"]

    def next3(team):
        res = []
        for f in fixtures:
            if f.get("event") is None:
                continue
            if f["team_h"] == team:
                res.append({"gw": f["event"], "opp": tb[f["team_a"]]["short_name"], "home": True, "fdr": f["team_h_difficulty"]})
            elif f["team_a"] == team:
                res.append({"gw": f["event"], "opp": tb[f["team_h"]]["short_name"], "home": False, "fdr": f["team_a_difficulty"]})
        return sorted(res, key=lambda x: x["gw"])[:3]

    squad = []
    for p in picks["picks"]:
        e = els[p["element"]]
        squad.append({
            "id": e["id"], "name": e["web_name"], "team": tb[e["team"]]["short_name"], "pos": POS[e["element_type"]],
            "price": e["now_cost"] / 10, "pts": e["total_points"], "gwPts": e["event_points"] * max(p["multiplier"], 1),
            "form": float(e["form"]), "own": float(e["selected_by_percent"]), "cap": p["is_captain"], "vice": p["is_vice_captain"],
            "bench": p["position"] > 11, "slot": p["position"], "status": e["status"], "news": e["news"],
            "chance": e.get("chance_of_playing_next_round"), "next": next3(e["team"]),
        })

    history = [{"gw": h["event"], "pts": h["points"], "total": h["total_points"], "rank": h["overall_rank"],
                "gwRank": h["rank"], "value": h["value"] / 10, "bank": h["bank"] / 10, "transfers": h["event_transfers"],
                "hit": h["event_transfers_cost"], "bench": h["points_on_bench"]} for h in hist["current"]]
    ev_by = {e["id"]: e for e in events}
    for h in history:
        e = ev_by.get(h["gw"], {})
        h["avg"] = e.get("average_entry_score")
        h["top"] = e.get("highest_score")

    chips = []
    for c in boot.get("chips", []):
        used = next((u["event"] for u in hist["chips"] if u["name"] == c["name"] and c["start_event"] <= u["event"] <= c["stop_event"]), None)
        chips.append({"name": CHIP_NAMES.get(c["name"], c["name"]), "window": [c["start_event"], c["stop_event"]], "used": used})

    leagues = []
    for lg in entry["leagues"]["classic"]:
        if lg.get("league_type") != "x":
            continue  # private leagues only; global/country ones are huge
        st = get(f"leagues-classic/{lg['id']}/standings/")
        rows = [{"rank": r["rank"], "prev": r["last_rank"], "manager": r["player_name"], "team": r["entry_name"],
                 "gw": r["event_total"], "total": r["total"], "me": r["entry"] == int(team_id)} for r in st["standings"]["results"][:50]]
        leagues.append({"id": lg["id"], "name": lg["name"], "rank": lg["entry_rank"], "prev": lg["entry_last_rank"],
                        "size": lg.get("rank_count") or len(rows), "standings": rows})

    players = [{"id": e["id"], "name": e["web_name"], "team": tb[e["team"]]["short_name"], "pos": POS[e["element_type"]],
                "price": e["now_cost"] / 10, "pts": e["total_points"], "form": float(e["form"]), "own": float(e["selected_by_percent"]),
                "status": e["status"]} for e in boot["elements"] if e["minutes"] > 0 or e["total_points"] > 0]

    eve = next(t for t in teams if t["short_name"] == "EVE")
    eve_next = next3(eve["id"])
    eve_fix = next((f for f in fixtures if f.get("event") and (f["team_h"] == eve["id"] or f["team_a"] == eve["id"])), None)
    last = hist["current"][-1] if hist["current"] else {}
    return {
        "meta": {"sample": False, "season": f"{datetime.now().year - (0 if datetime.now().month >= 7 else 1)}/{str(datetime.now().year + (1 if datetime.now().month >= 7 else 0))[2:]}",
                 "gw": cur["id"], "nextGw": nxt["id"] if nxt else None, "deadline": nxt["deadline_time"] if nxt else None,
                 "updated": datetime.now(timezone.utc).isoformat(timespec="minutes"), "gwFinished": cur["finished"],
                 "dataChecked": cur.get("data_checked", False)},
        "manager": {"id": int(team_id), "name": f"{entry['player_first_name']} {entry['player_last_name']}", "team": entry["name"],
                    "overallRank": entry["summary_overall_rank"], "rankPrev": hist["current"][-2]["overall_rank"] if len(hist["current"]) > 1 else None,
                    "totalPts": entry["summary_overall_points"], "gwPts": entry["summary_event_points"],
                    "bank": (last.get("bank") or 0) / 10, "value": (last.get("value") or 0) / 10,
                    "freeTransfers": free_transfers(hist["current"], hist["chips"]), "activeChip": picks.get("active_chip"),
                    "players": entry.get("player_region_name"), "totalManagers": boot.get("total_players")},
        "history": history, "chips": chips, "squad": squad, "leagues": leagues,
        "ticker": fdr_ticker(fixtures, teams, start_gw), "players": players,
        "everton": {"next": eve_next, "kickoff": eve_fix and eve_fix["kickoff_time"]},
    }


def sample():
    """Believable stand-in data so the page can be built before the live pull."""
    rnd = random.Random(1878)
    teams = ["ARS", "AVL", "BOU", "BRE", "BHA", "BUR", "CHE", "CRY", "EVE", "FUL", "LEE", "LIV", "MCI", "MUN", "NEW", "NFO", "SUN", "TOT", "WHU", "WOL"]
    names = {"ARS": "Arsenal", "AVL": "Aston Villa", "BOU": "Bournemouth", "BRE": "Brentford", "BHA": "Brighton", "BUR": "Burnley", "CHE": "Chelsea",
             "CRY": "Crystal Palace", "EVE": "Everton", "FUL": "Fulham", "LEE": "Leeds", "LIV": "Liverpool", "MCI": "Man City", "MUN": "Man Utd",
             "NEW": "Newcastle", "NFO": "Nott'm Forest", "SUN": "Sunderland", "TOT": "Spurs", "WHU": "West Ham", "WOL": "Wolves"}
    strength = {t: s for t, s in zip(teams, [5, 3, 3, 3, 3, 2, 4, 3, 3, 3, 2, 5, 5, 3, 4, 3, 2, 3, 2, 2])}
    gw, nxt = 17, 18
    pairs = list(teams)
    ticker = []
    sched = {}
    for g in range(nxt, nxt + 6):
        rnd.shuffle(pairs)
        for i in range(0, 20, 2):
            h, a = pairs[i], pairs[i + 1]
            sched.setdefault(h, {})[g] = [{"opp": a, "home": True, "fdr": min(5, max(2, strength[a] + (0 if rnd.random() < .6 else -1)))}]
            sched.setdefault(a, {})[g] = [{"opp": h, "home": False, "fdr": min(5, max(2, strength[h] + (1 if rnd.random() < .4 else 0)))}]
    for t in teams:
        ticker.append({"team": names[t], "short": t, "next": [{"gw": g, "games": sched[t][g]} for g in range(nxt, nxt + 6)]})

    def nx(t):
        return [dict(sched[t][g][0], gw=g) for g in range(nxt, nxt + 3)]

    raw = [  # name, team, pos, price, pts, form, own
        ("Pickford", "EVE", "GKP", 5.5, 78, 4.8, 21.4), ("Gabriel", "ARS", "DEF", 6.3, 84, 5.2, 34.1), ("Tarkowski", "EVE", "DEF", 5.6, 71, 4.6, 12.8),
        ("Munoz", "CRY", "DEF", 5.9, 69, 3.9, 18.2), ("Saka", "ARS", "MID", 10.2, 101, 6.8, 38.9), ("Salah", "LIV", "MID", 13.9, 124, 7.4, 46.3),
        ("Semenyo", "BOU", "MID", 7.8, 98, 7.1, 41.7), ("Ndiaye", "EVE", "MID", 6.6, 74, 5.9, 9.6), ("Haaland", "MCI", "FWD", 14.7, 139, 8.2, 68.5),
        ("Barry", "EVE", "FWD", 6.4, 72, 6.3, 7.4), ("Wood", "NFO", "FWD", 7.6, 61, 3.2, 15.1),
        ("Dubravka", "BUR", "GKP", 4.0, 49, 2.5, 11.0), ("Mitoma", "BHA", "MID", 6.3, 52, 3.0, 4.8), ("O'Brien", "EVE", "DEF", 4.6, 41, 2.8, 6.2),
        ("Guehi", "CRY", "DEF", 5.0, 47, 2.2, 9.9),
    ]
    squad = []
    for i, (n, t, p, pr, pts, f, own) in enumerate(raw):
        gp = max(1, round(f + rnd.uniform(-3, 4)))
        squad.append({"id": i + 1, "name": n, "team": t, "pos": p, "price": pr, "pts": pts, "gwPts": gp * (2 if n == "Haaland" else 1),
                      "form": f, "own": own, "cap": n == "Haaland", "vice": n == "Salah", "bench": i >= 11, "slot": i + 1,
                      "status": "d" if n == "Wood" else "a", "news": "Knock - 75% chance of playing" if n == "Wood" else "",
                      "chance": 75 if n == "Wood" else None, "next": nx(t)})
    history, rank, total = [], 2_400_000, 0
    for g in range(1, gw + 1):
        avg = rnd.randint(42, 64)
        pts = max(28, avg + rnd.randint(-14, 24)) if g != gw else sum(s["gwPts"] for s in squad if not s["bench"])
        total += pts
        rank = int(max(150_000, rank * (1 - (pts - avg) / 140) * rnd.uniform(.94, 1.04)))
        history.append({"gw": g, "pts": pts, "total": total, "rank": rank, "gwRank": rnd.randint(200_000, 6_000_000), "avg": avg,
                        "top": avg + rnd.randint(55, 90), "value": round(100 + g * .14 + rnd.uniform(-.2, .2), 1), "bank": .6,
                        "transfers": rnd.choice([0, 1, 1, 2]), "hit": 4 if g in (6, 13) else 0, "bench": rnd.randint(0, 14)})
    rivals = ["Toffee Apple XI", "Goodison Ghosts", "Dixie's Dynasty", "Blue Nose Ballers", "Park End Prophets", "Gwladys Street Gang",
              "Ferguson's Fury", "Kendall's Kids", "Hill Dickinson Heroes", "Bramley-Moore Dockers", "Nil Satis FC", "Prince Rupert's Tower"]
    st = []
    for i, r in enumerate(rivals):
        st.append({"team": r, "manager": "You" if i == 0 else f"Rival {i}", "total": total - (0 if i == 0 else rnd.randint(-60, 140)),
                   "gw": history[-1]["pts"] if i == 0 else rnd.randint(38, 88), "me": i == 0})
    st.sort(key=lambda r: -r["total"])
    for i, r in enumerate(st):
        r["rank"] = i + 1
        r["prev"] = max(1, min(len(st), i + 1 + rnd.choice([-2, -1, 0, 0, 1, 2])))
    me = next(r for r in st if r["me"])
    office = [dict(r) for r in st[:8]]
    lg2 = sorted(office, key=lambda r: -r["total"] + rnd.randint(-30, 30))
    for i, r in enumerate(lg2):
        r["rank"] = i + 1
    me2 = next(r for r in lg2 if r["me"])
    players = [{"id": s["id"], "name": s["name"], "team": s["team"], "pos": s["pos"], "price": s["price"], "pts": s["pts"],
                "form": s["form"], "own": s["own"], "status": s["status"]} for s in squad]
    extra = [("Palmer", "CHE", "MID", 10.4, 88, 5.6, 22.0), ("Watkins", "AVL", "FWD", 8.8, 70, 4.4, 10.3), ("Isak", "LIV", "FWD", 10.6, 80, 6.0, 17.9),
             ("Rice", "ARS", "MID", 7.1, 79, 5.5, 14.4), ("Garner", "EVE", "MID", 5.1, 58, 4.7, 3.1), ("Grealish", "EVE", "MID", 6.8, 77, 6.1, 19.5),
             ("Virgil", "LIV", "DEF", 6.1, 75, 4.9, 20.2), ("Raya", "ARS", "GKP", 5.9, 80, 4.5, 25.6), ("Bruno G.", "NEW", "MID", 6.9, 66, 4.0, 6.1),
             ("Mbeumo", "MUN", "MID", 8.2, 85, 5.8, 23.7), ("Cunha", "MUN", "MID", 8.0, 64, 4.1, 8.0), ("Dewsbury-Hall", "EVE", "MID", 5.0, 55, 4.3, 2.4),
             ("Thiago", "BRE", "FWD", 6.6, 83, 6.9, 24.4), ("Gyokeres", "ARS", "FWD", 9.1, 76, 5.0, 19.8), ("Keane", "EVE", "DEF", 4.6, 58, 4.4, 4.0)]
    for j, (n, t, p, pr, pts, f, own) in enumerate(extra):
        players.append({"id": 100 + j, "name": n, "team": t, "pos": p, "price": pr, "pts": pts, "form": f, "own": own, "status": "a"})
    now = datetime.now(timezone.utc)
    deadline = (now + timedelta(days=2)).replace(hour=11, minute=0, second=0, microsecond=0)
    return {
        "meta": {"sample": True, "season": "2026/27", "gw": gw, "nextGw": nxt, "deadline": deadline.isoformat(),
                 "updated": now.isoformat(timespec="minutes"), "gwFinished": True},
        "manager": {"id": 0, "name": "You", "team": "Toffee Apple XI", "overallRank": history[-1]["rank"], "rankPrev": history[-2]["rank"],
                    "totalPts": total, "gwPts": history[-1]["pts"], "bank": .6, "value": history[-1]["value"], "freeTransfers": 2,
                    "activeChip": None, "totalManagers": 12_400_000},
        "history": history,
        "chips": [{"name": "Wildcard", "window": [2, 19], "used": 9}, {"name": "Free Hit", "window": [2, 19], "used": None},
                  {"name": "Bench Boost", "window": [1, 19], "used": None}, {"name": "Triple Captain", "window": [1, 19], "used": 4},
                  {"name": "Wildcard", "window": [20, 38], "used": None}, {"name": "Free Hit", "window": [20, 38], "used": None},
                  {"name": "Bench Boost", "window": [20, 38], "used": None}, {"name": "Triple Captain", "window": [20, 38], "used": None}],
        "squad": squad,
        "leagues": [{"id": 1, "name": "Blues Mini-League", "rank": me["rank"], "prev": me["prev"], "size": len(st), "standings": st},
                    {"id": 2, "name": "Work League", "rank": me2["rank"], "prev": me2["prev"], "size": len(lg2), "standings": lg2}],
        "ticker": ticker, "players": players,
        "everton": {"next": nx("EVE"), "kickoff": (deadline + timedelta(hours=4)).isoformat()},
    }


def main():
    ap = argparse.ArgumentParser()
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--team", help="your FPL team ID (the number in fantasy.premierleague.com/entry/<ID>/event/..)")
    g.add_argument("--sample", action="store_true")
    ap.add_argument("--if-changed", action="store_true",
                    help="only rewrite when the gameweek, its status, points or rank moved; exit 3 if nothing changed")
    a = ap.parse_args()
    data = sample() if a.sample else live(a.team)
    if a.if_changed and os.path.exists(OUT):
        def key(d):
            m, mg = d.get("meta", {}), d.get("manager", {})
            return [m.get("gw"), m.get("gwFinished"), m.get("dataChecked"), m.get("deadline"), mg.get("totalPts"), mg.get("overallRank")]
        try:
            old = json.loads(open(OUT).read().split("= ", 1)[1].rstrip().rstrip(";"))
        except Exception:
            old = {}
        if key(old) == key(data):
            print("unchanged", f"GW{data['meta']['gw']}", "finished" if data["meta"].get("gwFinished") else "in progress")
            sys.exit(3)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        f.write("// Generated by scripts/fetch_fpl.py - do not edit by hand\nwindow.FPL = ")
        json.dump(data, f, separators=(",", ":"))
        f.write(";\n")
    print("wrote", os.path.relpath(OUT), "sample" if a.sample else f"team {a.team}", f"GW{data['meta']['gw']}")


if __name__ == "__main__":
    main()
