#!/usr/bin/env python3
"""Checks that the Fedora, Debian/Ubuntu and openSUSE package names in the
built-in catalog exist. Runs inside that distribution's container in CI:

    python3 ci/catalog-native-packages-test.py fedora|debian|opensuse

Reads the catalog files directly (no PyYAML needed), asks the package
manager about every name, prints every problem at once and exits 1 if
there were any.
"""
import glob, re, subprocess, sys

family = sys.argv[1]
wanted = {}
for path in sorted(glob.glob("catalog/*/*.yml")):
    text = open(path).read()
    entry_id = re.search(r"^id: (\S+)", text, re.M).group(1)
    m = re.search(rf"^  {family}:\n    packages: \[([^\]]*)\]", text, re.M)
    if m:
        for package in m.group(1).split(","):
            wanted.setdefault(package.strip(), []).append(entry_id)

def run(*args):
    return subprocess.run(args, capture_output=True, text=True)

def exists(package):
    if family == "fedora":
        out = run("dnf", "-q", "repoquery", "--qf", "%{name}\n", "--whatprovides", package).stdout
        return bool(out.strip())
    if family == "debian":
        r = run("apt-cache", "show", package)
        if r.returncode == 0 and r.stdout.strip():
            return True
        # A virtual package that a real one provides.
        return "Reverse Provides:" in run("apt-cache", "showpkg", package).stdout and \
            bool(run("apt-cache", "showpkg", package).stdout.split("Reverse Provides:")[1].strip())
    if family == "opensuse":
        r = run("zypper", "--non-interactive", "--quiet", "search", "--match-exact", "--provides", package)
        return r.returncode == 0
    sys.exit(f"unknown family {family}")

missing = [(p, ids) for p, ids in sorted(wanted.items()) if not exists(p)]
print(f"Checked {len(wanted)} {family} packages.")
for package, ids in missing:
    print(f"MISSING {family}: {', '.join(ids)}: '{package}'")
sys.exit(1 if missing else 0)
