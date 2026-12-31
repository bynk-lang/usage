#!/usr/bin/env python3
"""Writes a routes.bynk: a Bynk API's HTTP routes, and the actor each is for.

    tools/make-routes.py <the API's src folder> <file to write>

deploy.sh runs it. It stops, writing nothing, on a route it can't count: one with
several actors, no actor, or a pattern it doesn't know.
"""
import pathlib
import re
import sys

ROUTE = re.compile(r'^[ \t]*on ([A-Z]+)\("([^"]*)"\)(.*?)\{[ \t]*$', re.S | re.M)
ACTOR = re.compile(r"\bby\s+(?:\w+\s*:\s*)?(\w+)\s*(\|?)")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    routes, wrong, declared = [], [], 0
    for file in sorted(pathlib.Path(sys.argv[1]).rglob("*.bynk")):
        text = file.read_text()
        declared += len(re.findall(r'^[ \t]*on [A-Z]+\("', text, re.M))
        for method, path, rest in ROUTE.findall(text):
            actor = ACTOR.search(rest)
            if not actor or actor[2] or method == "ANY" or re.search(r"[*{}]", path):
                wrong.append(f"{file.name}: {method} {path}")
            else:
                routes.append((method, path, actor[1]))
    if wrong:
        sys.exit("Can't count these routes:\n  " + "\n  ".join(wrong))
    if not routes or len(routes) != declared:
        sys.exit(f"Read {len(routes)} of {declared} routes")
    if len({(m, p) for m, p, _ in routes}) != len(routes):
        sys.exit("The same route is declared twice")
    # Bynk's own order: compared part by part, a fixed part before a `:name`.
    routes.sort(key=lambda r: (r[0], [(part.startswith(":"), part) for part in r[1].split("/")]))
    lines = [f'\tRoute {{ method: "{m}", path: "{p}", actor: "{a}" }},\n' for m, p, a in routes]
    pathlib.Path(sys.argv[2]).write_text(
        "context usage.counter\n\nuses usage.routes\n\n"
        "// Written by tools/make-routes.py.\n"
        "const Routes: List[Route] = [\n" + "".join(lines) + "]\n"
    )
    print(f"{len(routes)} routes")


main()
