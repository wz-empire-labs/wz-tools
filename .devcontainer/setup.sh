#!/usr/bin/env bash
# Installs and benchmarks: ffmpeg, Playwright, Piper, Kokoro, givemotion, HyperFrames
OUT=/workspaces/wz-tools/BENCH.md
LOG=/workspaces/wz-tools/setup.log
: > "$OUT"
: > "$LOG"
say(){ echo "$*" | tee -a "$OUT" >> "$LOG"; }
export DEBIAN_FRONTEND=noninteractive
say "# Codespace benchmark"
say ""
say "Started: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
say ""
say "## Hardware"
say '```'
say "nproc: $(nproc)"
say "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs)"
say "mem: $(free -g | awk '/^Mem:/{print $2" GB total, "$7" GB available"}')"
say "disk: $(df -h /workspaces | tail -1 | awk '{print $4" free"}')"
say "node: $(node -v 2>/dev/null)"
say "python: $(python3 -V 2>/dev/null)"
say '```'
say ""

say "### apt: ffmpeg, espeak-ng, python3-venv"
sudo apt-get update -qq >> "$LOG" 2>&1
sudo apt-get install -y -qq ffmpeg espeak-ng python3-venv python3-pip libsndfile1 >> "$LOG" 2>&1
say "- apt install exit: $?"
say "- ffmpeg: $(ffmpeg -version 2>/dev/null | head -1)"
say ""

say "## ffmpeg"
say '```'
cd /workspaces/wz-tools
ffmpeg -hide_banner -loglevel error -f lavfi -i testsrc2=size=1080x1920:rate=30:duration=10 -f lavfi -i sine=frequency=220:duration=10 -c:v libx264 -preset veryfast -crf 23 -c:a aac -b:a 128k -y bench_in.mp4 >> "$LOG" 2>&1
t0=$(date +%s.%N)
ffmpeg -hide_banner -loglevel error -i bench_in.mp4 -vf "scale=720:1280,fps=30" -c:v libx264 -preset veryfast -crf 23 -c:a aac -y bench_out.mp4 >> "$LOG" 2>&1
t1=$(date +%s.%N)
say "encode+scale 10s 1080x1920 -> 720x1280 veryfast: $(awk "BEGIN{print $t1-$t0}") s"
t0=$(date +%s.%N)
ffmpeg -hide_banner -loglevel error -i bench_in.mp4 -c:v libx264 -preset medium -crf 20 -c:a copy -y bench_med.mp4 >> "$LOG" 2>&1
t1=$(date +%s.%N)
say "re-encode preset medium: $(awk "BEGIN{print $t1-$t0}") s"
say '```'
say ""

say "## Piper (pip piper-tts)"
python3 -m venv /workspaces/venv >> "$LOG" 2>&1
. /workspaces/venv/bin/activate
pip install -q --upgrade pip >> "$LOG" 2>&1
pip install -q piper-tts >> "$LOG" 2>&1
say "- pip install exit: $?"
mkdir -p /workspaces/models
python3 - >> "$LOG" 2>&1 <<'PY'
import urllib.request, os
base="https://huggingface.co/rhasspy/piper-voices/resolve/main/en/en_US/lessac/medium/"
for f in ["en_US-lessac-medium.onnx","en_US-lessac-medium.onnx.json"]:
    p="/workspaces/models/"+f
    if not os.path.exists(p):
        urllib.request.urlretrieve(base+f, p)
print("models ok")
PY
say "- model download: $?"
echo "Editing is the difference between footage and a video. Cut on the beat, add sound, keep it clean." > /workspaces/tts.txt
t0=$(date +%s.%N)
python3 -m piper --model /workspaces/models/en_US-lessac-medium.onnx --output_file /workspaces/piper.wav < /workspaces/tts.txt >> "$LOG" 2>&1
t1=$(date +%s.%N)
say '```'
say "sentence (91 chars) synth: $(awk "BEGIN{print $t1-$t0}") s"
say "audio length: $(ffprobe -v error -show_entries format=duration -of csv=p=0 /workspaces/piper.wav 2>/dev/null) s"
say '```'
say ""

say "## Kokoro (pip kokoro, CPU)"
pip install -q kokoro soundfile >> "$LOG" 2>&1
say "- pip install exit: $?"
t0=$(date +%s.%N)
python3 - >> "$LOG" 2>&1 <<'PY'
from kokoro import KPipeline
import soundfile as sf, numpy as np
p = KPipeline(lang_code='a')
text = open('/workspaces/tts.txt').read().strip()
chunks=[a for _,_,a in p(text, voice='af_heart', speed=1.0)]
a = np.concatenate([c.numpy() if hasattr(c,'numpy') else np.asarray(c) for c in chunks])
sf.write('/workspaces/kokoro.wav', a, 24000)
print("ok", len(a))
PY
t1=$(date +%s.%N)
say '```'
say "first run incl model load + synth: $(awk "BEGIN{print $t1-$t0}") s"
say "audio length: $(ffprobe -v error -show_entries format=duration -of csv=p=0 /workspaces/kokoro.wav 2>/dev/null) s"
say '```'
say ""

say "## Playwright"
npm i -q playwright >> "$LOG" 2>&1
npx playwright install --with-deps chromium >> "$LOG" 2>&1
say "- install exit: $?"
cat > /workspaces/pw.js <<'JS'
const { chromium } = require('playwright');
(async () => {
  const t0 = Date.now();
  const b = await chromium.launch();
  const t1 = Date.now();
  const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
  await p.setContent('<body style="margin:0;background:#05070A"><h1 style="color:#C4FF3F;font:700 90px sans-serif;padding:120px">WZ TEST</h1></body>');
  const t2 = Date.now();
  for (let i = 0; i < 30; i++) {
    await p.evaluate((i) => { document.querySelector('h1').style.transform = `translateX(${i*10}px)`; }, i);
    await p.screenshot({ path: `/workspaces/f_${String(i).padStart(3,'0')}.png` });
  }
  const t3 = Date.now();
  await p.screenshot({ path: '/workspaces/pw_still.png' });
  await b.close();
  console.log(JSON.stringify({ launch_ms: t1-t0, page_ms: t2-t1, frames30_ms: t3-t2, per_frame_ms: Math.round((t3-t2)/30) }));
})();
JS
cd /workspaces/wz-tools && cp /workspaces/pw.js . && node pw.js > /workspaces/pw.out 2>>"$LOG"
say '```'
say "$(cat /workspaces/pw.out)"
say '```'
say ""

say "## givemotion"
say '```'
cd /workspaces && npx --yes givemotion@latest init gm-demo >> "$LOG" 2>&1
say "init exit: $?"
cd /workspaces/gm-demo 2>/dev/null && npx --yes givemotion@latest doctor >> "$LOG" 2>&1
say "doctor exit: $?"
t0=$(date +%s.%N)
npx --yes givemotion@latest render >> "$LOG" 2>&1
rc=$?
t1=$(date +%s.%N)
say "render exit: $rc, time: $(awk "BEGIN{print $t1-$t0}") s"
ls -la out/ 2>/dev/null | head -5 | tee -a "$OUT" >> "$LOG"
say '```'
say ""

say "## HyperFrames"
say '```'
npm i -g hyperframes >> "$LOG" 2>&1
say "npm i -g hyperframes exit: $?"
say "version: $(hyperframes --version 2>&1 | head -2)"
say '```'
say ""
say "Finished: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
