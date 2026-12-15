import html
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

chrome_exe = sys.argv[1]
res_dir = sys.argv[2]
shots_dir = os.path.join(res_dir, "screenshots")
os.makedirs(shots_dir, exist_ok=True)

MAPPING = [
    ("thuchanh_setup.txt", "thuchanh_setup.png", "Hadoop 3.3.6 + Pig 0.17.0 Cluster Setup"),
    ("thuchanh_bai1_5.txt", "thuchanh_bai1_5.png", "Thuc Hanh Bai 1-5 (1987-1996)"),
    ("thuchanh_muc6.txt", "thuchanh_muc6.png", "Thuc Hanh Muc 6.1-6.6"),
    ("bt01_output.txt", "bt01_1.png", "BT01 - Schema & 10 dong dau 1987.csv (local)"),
    ("bt02_output.txt", "bt02_1.png", "BT02 - So chuyen bay theo nam"),
    ("bt03_output.txt", "bt03_1.png", "BT03 - So chuyen bi huy theo thang"),
    ("bt04_output.txt", "bt04_1.png", "BT04 - Top 10 hang nhieu chuyen nhat"),
    ("bt05_output.txt", "bt05_1.png", "BT05 - Top 10 tuyen bay nhieu chuyen nhat"),
    ("bt06_output.txt", "bt06_1.png", "BT06 - ArrDelay TB theo ngay trong tuan"),
    ("bt07_output.txt", "bt07_1.png", "BT07 - Top 5 hang tong quang duong bay"),
    ("bt08_output.txt", "bt08_1.png", "BT08 - So chuyen chuyen huong theo nam"),
    ("bt09_output.txt", "bt09_1.png", "BT09 - Top 5 chuyen bay tre nhieu nhat"),
    ("bt10_output.txt", "bt10_1.png", "BT10 - HDFS STORE & Pig EXPLAIN"),
    ("bt11_output.txt", "bt11_1.png", "BT11 - Ty le huy chuyen theo hang (>= 10,000)"),
    ("bt12_output.txt", "bt12_1.png", "BT12 - Nguyen nhan huy chuyen (CancellationCode)"),
    ("bt13_output.txt", "bt13_1.png", "BT13 - JOIN & COGROUP voi carriers.csv"),
    ("bt14_output.txt", "bt14_1.png", "BT14 - Phan loai muc do tre theo hang"),
    ("bt15_output.txt", "bt15_1.png", "BT15 - Danh gia hieu nang Pig (6 cau hinh)"),
    ("bt16_output.txt", "bt16_1.png", "BT16 - Tong ArrDelay duong theo nam"),
    ("bt17_output.txt", "bt17_1.png", "BT17 - Ty le huy chuyen theo thang"),
    ("bt18_output.txt", "bt18_1.png", "BT18 - Top 10 san bay den dong nhat"),
    ("bt19_output.txt", "bt19_1.png", "BT19 - DepDelay TB theo gio khoi hanh"),
    ("bt21_output.txt", "bt21_1.png", "BT21 - San bay tre nhat moi hang"),
    ("bt22_output.txt", "bt22_1.png", "BT22 - Xu huong tre > 15 phut theo nam"),
    ("bt23_output.txt", "bt23_1.png", "BT23 - Chat luong du lieu (NA & Drop vs Zero)"),
    ("bt24_output.txt", "bt24_1.png", "BT24 - Thong ke theo ngay yyyy-mm-dd"),
    ("bt25_output.txt", "bt25_1.png", "BT25 - So sanh Apache Pig vs PySpark DataFrame"),
]


def render_one(txt_path, png_path, title):
    with open(txt_path, "r", encoding="utf-8", errors="replace") as f:
        body = f.read().rstrip()
    lines = body.splitlines()
    height = max(360, min(1550, 115 + len(lines) * 19))
    doc = f"""<!doctype html>
<html><head><meta charset="utf-8"><style>
body {{ margin: 0; padding: 16px; background: #0f172a; font-family: Consolas, 'Courier New', monospace; }}
.win {{ background: #1e293b; border-radius: 10px; border: 1px solid #334155; overflow: hidden; }}
.bar {{ background: #0b1220; padding: 9px 14px; color: #cbd5e1; font-size: 13px; display: flex; align-items: center; gap: 8px; border-bottom: 1px solid #334155; }}
.dot {{ width: 11px; height: 11px; border-radius: 50%; display: inline-block; }}
pre {{ margin: 0; padding: 14px 18px; color: #e2e8f0; font-size: 13px; line-height: 1.4; white-space: pre-wrap; word-break: break-word; }}
</style></head><body>
<div class="win">
  <div class="bar">
    <span class="dot" style="background:#ef4444"></span>
    <span class="dot" style="background:#f59e0b"></span>
    <span class="dot" style="background:#22c55e"></span>
    <span style="margin-left:8px;font-weight:bold;">hadoopuser@hadoop-master — {html.escape(title)}</span>
  </div>
  <pre>{html.escape(body)}</pre>
</div></body></html>"""
    with tempfile.NamedTemporaryFile("w", suffix=".html", delete=False, encoding="utf-8") as tf:
        tf.write(doc)
        tmp_html = tf.name
    tmp_profile = tempfile.mkdtemp(prefix="chrome_pig_")
    try:
        subprocess.run(
            [
                chrome_exe,
                "--headless=new",
                "--no-sandbox",
                "--disable-gpu",
                "--hide-scrollbars",
                f"--user-data-dir={tmp_profile}",
                f"--window-size=1180,{height}",
                f"--screenshot={os.path.abspath(png_path)}",
                pathlib.Path(tmp_html).as_uri(),
            ],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        assert os.path.exists(png_path) and os.path.getsize(png_path) > 0, f"Empty/missing PNG: {png_path}"
    finally:
        os.unlink(tmp_html)
        shutil.rmtree(tmp_profile, ignore_errors=True)


for txt_name, png_name, title in MAPPING:
    src = os.path.join(res_dir, txt_name)
    if not os.path.exists(src):
        print(f"[SKIP] Missing {src}")
        continue
    render_one(src, os.path.join(shots_dir, png_name), title)
    print(f"[RENDERED] {png_name}")
