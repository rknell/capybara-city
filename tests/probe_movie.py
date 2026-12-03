"""Verify the standalone movie emitted by tests/movie_export.gd using a separate decoder."""
import array
import json
import subprocess
import sys

path = sys.argv[1]
info = json.loads(subprocess.check_output([
    "ffprobe", "-v", "error", "-show_streams", "-of", "json", path
]))
video, audio = info["streams"]
if "--episode" in sys.argv:
    count = int(video["nb_frames"])
    assert count >= 1800 and video["r_frame_rate"] == "30/1"
    assert video["codec_name"] == "h264" and audio["codec_name"] == "aac" and audio["sample_rate"] == "48000"
    assert abs(float(video["duration"]) - count / 30) < 1/30
    assert abs(float(audio["duration"]) - count / 30) < 1/30
    # Decode a 2x2 patch from every frame and audio at 400 samples per video frame.
    visual = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-an", "-vf", "crop=2:2:20:20", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"])
    assert len(visual) == count * 12
    pcm = array.array("h")
    pcm.frombytes(subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-vn", "-ac", "1", "-ar", "12000", "-f", "s16le", "-"]))
    if sys.byteorder != "little":
        pcm.byteswap()
    visual_edges, sound_edges = [], []
    prev_visual = prev_audio = False
    for frame in range(count):
        visible = visual[frame * 12] > 220
        audible = max(map(abs, pcm[frame * 400:(frame + 1) * 400]), default=0) > 5000
        if visible != prev_visual:
            visual_edges.append(frame)
        if audible != prev_audio:
            sound_edges.append(frame)
        prev_visual, prev_audio = visible, audible
    edges = [f for pos in [30, count // 2, count - 30] for f in [pos, pos + 6]]
    assert visual_edges == edges, visual_edges
    assert len(sound_edges) == len(edges) and all(abs(a - b) <= 1 for a, b in zip(edges, sound_edges)), sound_edges
    print(f"{count} frames at 30 fps. Visual edges {visual_edges}, audio edges {sound_edges}.")
    raise SystemExit(0)

assert (video["codec_name"], video["pix_fmt"], video["r_frame_rate"], video["nb_frames"]) == ("h264", "yuv420p", "30/1", "15")
assert (video["width"], video["height"]) == (160, 90)
assert audio["codec_name"] == "aac" and audio["sample_rate"] == "48000"
assert abs(float(audio["duration"]) - 0.5) < 0.04

pixels = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-an", "-pix_fmt", "rgb24", "-f", "rawvideo", "-"])
stride = video["width"] * video["height"] * 3
for frame in range(15):
    rgb = pixels[frame * stride:(frame + 1) * stride]
    means = [sum(rgb[i::3]) / (stride / 3) for i in range(3)]
    primary, secondary = (0, 2) if frame < 8 else (2, 0)
    assert means[primary] > 230 and means[secondary] < 20 and means[1] < 20, (frame, means)

pcm = array.array("h")
pcm.frombytes(subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-vn", "-ac", "1", "-ar", "48000", "-f", "s16le", "-"]))
if sys.byteorder != "little":
    pcm.byteswap()
for start, end, active in [(0.02, 0.07, False), (0.14, 0.35, True), (0.44, 0.48, False)]:
    part = pcm[round(start * 48000):round(end * 48000)]
    peak = max(map(abs, part))
    assert (peak > 5000 if active else peak < 300), (start, end, peak)
print("Verified 15 frames, shot colors, cut and audible dialogue timing.")
