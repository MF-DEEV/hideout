#!/bin/zsh
# Prints the Control Centre AudioVideoModule window state once per second from a windowdump jsonl.
python3 -I -c '
import json,sys,time
t0=None
for l in open(sys.argv[1]):
    s=json.loads(l); t0=t0 or s["t"]
    av=[(int(w["width"]),w["onScreen"]) for w in s["windows"] if w["ownerName"]=="Control Centre" and w["name"]=="AudioVideoModule"]
    print("%5.1fs" % (s["t"]-t0), av)
' "$1"
