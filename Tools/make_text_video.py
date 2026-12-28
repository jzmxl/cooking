"""Draws a silent, TikTok-style cooking video with amounts popping up. Made-up content, for testing the screen reader."""
import subprocess, sys, glob
out = sys.argv[1]
font = next(f for f in glob.glob('/usr/share/fonts/**/*Bold.ttf', recursive=True) if 'DejaVuSans-Bold' in f or 'LiberationSans-Bold' in f)
shows = [(0, 3, 'CREAMY TOMATO ORZO', 60), (3, 5.5, '1 onion', 54), (5.5, 8, '3 garlic cloves', 54), (8, 11, 'Fry for 5 mins', 54), (11, 14, '300g orzo', 54),
         (14, 17, '400g tin chopped tomatoes', 44), (17, 20, '500ml vegetable stock', 46), (20, 23.5, 'Simmer 10 mins', 54), (23.5, 26, '50g parmesan', 54)]
f = "[0:v]hue=s=0.7"
def box(t, size, x, y, a=0, b=99, alpha=1): return f",drawtext=fontfile={font}:text='{t}':fontsize={size}:fontcolor=white@{alpha}:borderw=4:bordercolor=black@{alpha}:x={x}:y={y}:enable='between(t,{a},{b}-0.05)'"
for a, b, t, s in shows: f += box(t, s, '(w-text_w)/2', 'h*0.4', a, b)
f += box('TikTok', 34, 30, 90, alpha=0.8) + box('@orzo.queen', 24, 30, 135, alpha=0.8) + "[v]"
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'lavfi', '-i', 'testsrc2=s=720x1280:r=24:d=26', '-filter_complex', f, '-map', '[v]', '-c:v', 'libx264', '-crf', '32', '-pix_fmt', 'yuv420p', out], check=True)
