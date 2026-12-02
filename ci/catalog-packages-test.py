#!/usr/bin/env python3
"""Checks that every package the built-in catalog names really exists.

Runs inside an Arch Linux container in CI: official packages are looked up
with `pacman -Si`, AUR packages with the AUR's web API. Prints every problem
at once, then exits 1 if there were any.
"""
import json, subprocess, sys, urllib.parse, urllib.request

DOTFORGE = sys.argv[1] if len(sys.argv) > 1 else "dotforge"

def run_json(*args):
    out = subprocess.run([DOTFORGE, "--json", *args], capture_output=True, text=True, check=True).stdout
    return json.loads(out)["data"]

entries = run_json("catalog", "list")["entries"]
repo, aur = {}, {}
for summary in entries:
    entry = run_json("catalog", "show", summary["id"])
    arch = (entry.get("installation") or {}).get("arch") or {}
    for p in arch.get("packages", []):
        repo.setdefault(p, []).append(entry["id"])
    for p in arch.get("aur", []):
        aur.setdefault(p, []).append(entry["id"])

problems, notes = [], []

def in_repos(package):
    """A package or a package group (like 'gnome') in the enabled repositories."""
    if subprocess.run(["pacman", "-Si", package], capture_output=True).returncode == 0:
        return True
    return subprocess.run(["pacman", "-Sg", package], capture_output=True).returncode == 0

def suggestions(package, ids):
    """Similar names in the repositories and the AUR, to make fixing easy.

    Searches for the package name without -bin/-git, its first word, and the
    catalog id, because projects often rename their packages."""
    words = package.replace("-bin", "").replace("-git", "")
    terms = list(dict.fromkeys([words, words.split("-")[0], *ids]))
    found = []
    for term in terms:
        if len(term) < 3:
            continue
        found += subprocess.run(["pacman", "-Ssq", f"^{term}"], capture_output=True, text=True).stdout.split()
        try:
            url = "https://aur.archlinux.org/rpc/v5/search/" + urllib.parse.quote(term) + "?by=name"
            with urllib.request.urlopen(url, timeout=60) as reply:
                results = sorted(json.load(reply)["results"], key=lambda r: -r.get("NumVotes", 0))
                found += ["aur/" + r["Name"] for r in results[:5]]
        except Exception as error:  # the hint is optional
            found.append(f"(AUR search for {term} failed: {error})")
    found = list(dict.fromkeys(found))
    return ", ".join(found[:15]) or "nothing similar"

for package, ids in sorted(repo.items()):
    if not in_repos(package):
        problems.append(f"{', '.join(ids)}: '{package}' is not in the official repositories; similar: {suggestions(package, ids)}")

names = sorted(aur)
known = {}
for start in range(0, len(names), 100):
    query = "&".join("arg[]=" + urllib.parse.quote(n) for n in names[start:start + 100])
    with urllib.request.urlopen(f"https://aur.archlinux.org/rpc/v5/info?{query}", timeout=60) as reply:
        for result in json.load(reply)["results"]:
            known[result["Name"]] = result
for package in names:
    ids = ", ".join(aur[package])
    if package not in known:
        in_repo = subprocess.run(["pacman", "-Si", package], capture_output=True).returncode == 0
        hint = " (it IS in the official repositories: move it to 'packages')" if in_repo else ""
        problems.append(f"{ids}: '{package}' is not in the AUR{hint}; similar: {suggestions(package, aur[package])}")
    elif known[package].get("OutOfDate"):
        notes.append(f"{ids}: AUR package '{package}' is flagged out of date")
    if package in known and subprocess.run(["pacman", "-Si", package], capture_output=True).returncode == 0:
        notes.append(f"{ids}: '{package}' is in the official repositories too; prefer 'packages'")

print(f"Checked {len(repo)} official and {len(aur)} AUR packages from {len(entries)} entries.")
for note in notes:
    print("note:", note)
for problem in problems:
    print("PROBLEM:", problem)
sys.exit(1 if problems else 0)
