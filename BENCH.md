# Codespace benchmark

Started: 2026-11-30T12:18:37Z

## Hardware
```
nproc: 2
cpu: AMD EPYC 7763 64-Core Processor
mem: 7 GB total, 6 GB available
disk: 9.5G free
node: v22.23.5
python: Python 3.13.5
```

### apt: ffmpeg, espeak-ng, python3-venv
- apt install exit: 0
- ffmpeg: ffmpeg version 7.1.5-0+deb13u1 Copyright (c) 2000-2026 the FFmpeg developers

## ffmpeg
```
encode+scale 10s 1080x1920 -> 720x1280 veryfast: 7.13688 s
re-encode preset medium: 21.3089 s
```

## Piper (pip piper-tts)
- pip install exit: 0
- model download: 0
```
sentence (91 chars) synth: 2.83824 s
audio length: 5.294150 s
```

## Kokoro (pip kokoro, CPU)
- pip install exit: 1
```
first run incl model load + synth: 0.027086 s
audio length:  s
```

## Playwright
- install exit: 0
```
{"launch_ms":3892,"page_ms":245,"frames30_ms":2096,"per_frame_ms":70}
```

## givemotion
```
init exit: 0
doctor exit: 0
render exit: 1, time: 1.64451 s
```

## HyperFrames
```
npm i -g hyperframes exit: 0
version: 0.10.2
```

Finished: 2026-11-30T12:28:59Z
