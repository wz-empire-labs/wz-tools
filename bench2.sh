#!/usr/bin/env bash
# Round 2: Kokoro (onnx) + givemotion render, results into BENCH2.md
set -u
cd /workspaces/wz-tools
OUT=BENCH2.md
: > "$OUT"
say(){ echo "$*" | tee -a "$OUT"; }
VENV=/workspaces/venv/bin
say "# Round 2 benchmark"
say "Run: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
say ""
say "## Kokoro (kokoro-onnx, no torch)"
$VENV/pip install -q kokoro-onnx soundfile 2>&1 | tail -3
say "- install exit: $?"
$VENV/python - <<'PY' 2>&1 | tail -5
import urllib.request as u, os
base="https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0/"
for f in ["kokoro-v1.0.onnx","voices-v1.0.bin"]:
    p="/workspaces/"+f
    if not os.path.exists(p):
        print("downloading", f)
        u.urlretrieve(base+f, p)
print("MODELS_OK")
PY
say "- models exit: $?"
$VENV/python - <<'PY' 2>&1 | tail -5
import time, soundfile as sf
t0=time.time()
from kokoro_onnx import Kokoro
k=Kokoro('/workspaces/kokoro-v1.0.onnx','/workspaces/voices-v1.0.bin')
t1=time.time()
s,a=k.create(open('/workspaces/tts.txt').read().strip(), voice='af_heart', speed=1.0, lang='en-us')
t2=time.time()
sf.write('/workspaces/kokoro.wav',a,24000)
print(f"KOKORO_LOAD {t1-t0:.2f}s SYNTH {t2-t1:.2f}s AUDIO {len(a)/24000:.2f}s RTF {(t2-t1)/(len(a)/24000):.2f}")
PY
say "- kokoro exit: $?"
say ""
say "## givemotion render"
say '```'
cd /workspaces/gm-demo 2>/dev/null || { say "gm-demo missing"; exit 1; }
t0=$(date +%s.%N)
npx givemotion render > /workspaces/gm.out 2>&1
rc=$?
t1=$(date +%s.%N)
say "render exit: $rc, time: $(awk "BEGIN{print $t1-$t0}") s"
say "last lines:"
tail -15 /workspaces/gm.out
say '```'
say ""
say "## HyperFrames smoke test"
say '```'
cd /workspaces/wz-tools
say "version: $(hyperframes --version 2>&1 | head -1)"
say '```'
say "Finished: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
cd /workspaces/wz-tools
git add -A
git commit -qm "round2 benchmark" || true
git push -q origin HEAD 2>&1 | tail -2
