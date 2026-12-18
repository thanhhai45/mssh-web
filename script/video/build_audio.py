"""Synthesises the narration with Microsoft's neural voices (edge-tts), then
lays the clips on one timeline and writes subtitle cues from word timings.

  python build_audio.py OUT_DIR
Writes OUT_DIR/narration.m4a, OUT_DIR/timeline.json and OUT_DIR/subtitles.vtt.
"""
import asyncio, json, pathlib, re, subprocess, sys
import edge_tts, imageio_ffmpeg

HERE = pathlib.Path(__file__).parent
OUT = pathlib.Path(sys.argv[1]); OUT.mkdir(parents=True, exist_ok=True)
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
CFG = json.loads((HERE / "narration.json").read_text())
LINE = 44          # characters per subtitle line
LEAD_IN = 0.6      # silence before the first word

async def synth(scene, path):
    v = CFG["voices"][scene["voice"]]
    com = edge_tts.Communicate(scene["text"], v["name"], rate=v["rate"], pitch=v["pitch"], boundary="WordBoundary")
    words = []
    with open(path, "wb") as f:
        async for chunk in com.stream():
            if chunk["type"] == "audio":
                f.write(chunk["data"])
            elif chunk["type"] == "WordBoundary":
                words.append({"t": chunk["offset"] / 1e7, "d": chunk["duration"] / 1e7, "w": chunk["text"]})
    return words

def duration(path):
    err = subprocess.run([FFMPEG, "-i", str(path)], capture_output=True, text=True).stderr
    h, m, s = re.search(r"Duration: (\d+):(\d+):([\d.]+)", err).groups()
    return int(h) * 3600 + int(m) * 60 + float(s)

def cues_from(text, words, offset):
    """Groups words into cues of at most two lines, breaking after punctuation when it can."""
    tokens = text.split()
    # Map each spoken word back to the original token (keeps punctuation and casing).
    timed, wi = [], 0
    for tok in tokens:
        core = re.sub(r"[^\w]", "", tok).lower()
        while wi < len(words) and re.sub(r"[^\w]", "", words[wi]["w"]).lower() == "":
            wi += 1
        if wi < len(words):
            w = words[wi]
            if core and re.sub(r"[^\w]", "", w["w"]).lower().startswith(core[:3]):
                timed.append((tok, w["t"], w["t"] + w["d"])); wi += 1; continue
        prev_end = timed[-1][2] if timed else 0
        timed.append((tok, prev_end, prev_end + 0.25))
    # Split into sentences, then split long sentences into balanced pieces,
    # preferring a break after a comma, so no cue ends on a dangling word.
    sentences, cur = [], []
    for item in timed:
        cur.append(item)
        if item[0][-1] in ".?!":
            sentences.append(cur); cur = []
    if cur:
        sentences.append(cur)

    def length(items):
        return len(" ".join(t for t, *_ in items))

    def split(items):
        if length(items) <= LINE * 2 - 6:
            return [items]
        best, best_score = None, None
        total = length(items)
        for k in range(2, len(items) - 1):
            left, right = length(items[:k]), length(items[k:])
            score = abs(left - right) - (14 if items[k - 1][0][-1] in ",:;—" else 0)
            if left > LINE * 2 - 6 or right > LINE * 2 - 6:
                score += 1000 + max(left, right)
            if best_score is None or score < best_score:
                best, best_score = k, score
        return split(items[:best]) + split(items[best:])

    cues = []
    for sentence in sentences:
        for piece in split(sentence):
            cues.append({"start": piece[0][1] + offset, "end": piece[-1][2] + offset, "text": " ".join(t for t, *_ in piece)})
    for a, b in zip(cues, cues[1:]):
        a["end"] = min(max(a["end"] + 0.25, a["end"]), b["start"] - 0.05)
    return cues

async def main():
    t, timeline, cues, inputs, filters = LEAD_IN, [], [], [], []
    for i, scene in enumerate(CFG["scenes"]):
        clip = OUT / f"{i:02d}-{scene['id']}.mp3"
        words = await synth(scene, clip)
        d = duration(clip)
        timeline.append({**scene, "start": round(t, 3), "speech": round(d, 3)})
        cues += cues_from(scene["text"], words, t)
        inputs += ["-i", str(clip)]
        ms = int(t * 1000)
        filters.append(f"[{i}:a]adelay={ms}|{ms},aresample=48000[a{i}]")
        t += d + CFG["gap"]
        print(f"{scene['id']:12s} {timeline[-1]['start']:6.2f}s +{d:5.2f}s  {scene['voice']}")
    total = t + 1.6
    for k, scene in enumerate(timeline):
        scene["end"] = timeline[k + 1]["start"] if k + 1 < len(timeline) else total
    n = len(timeline)
    graph = ";".join(filters) + ";" + "".join(f"[a{i}]" for i in range(n)) + \
        f"amix=inputs={n}:normalize=0,apad,atrim=0:{total:.3f},loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000[out]"
    subprocess.run([FFMPEG, "-y", "-loglevel", "error", *inputs, "-filter_complex", graph, "-map", "[out]",
                    "-c:a", "aac", "-b:a", "192k", str(OUT / "narration.m4a")], check=True)
    (OUT / "timeline.json").write_text(json.dumps({"duration": round(total, 3), "scenes": timeline, "cues": cues}, indent=1))
    def ts(x):
        h, r = divmod(x, 3600); m, s = divmod(r, 60)
        return f"{int(h):02d}:{int(m):02d}:{s:06.3f}"
    vtt = "WEBVTT\n\n" + "\n".join(f"{k + 1}\n{ts(c['start'])} --> {ts(c['end'])}\n{c['text']}\n" for k, c in enumerate(cues))
    (OUT / "subtitles.vtt").write_text(vtt)
    print(f"total {total:.1f}s, {len(cues)} cues")

asyncio.run(main())
