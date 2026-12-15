import os
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

res_dir = sys.argv[1]
csv_dir = os.path.join(res_dir, "csv")
shots = os.path.join(res_dir, "screenshots")
os.makedirs(shots, exist_ok=True)


def read_noheader(name, cols):
    p = os.path.join(csv_dir, name)
    if not os.path.exists(p) or os.path.getsize(p) == 0:
        return None
    df = pd.read_csv(p, header=None, names=cols)
    return df


def save_fig(fig, fname):
    out = os.path.join(shots, fname)
    fig.tight_layout()
    fig.savefig(out, dpi=140)
    plt.close(fig)
    print(f"[CHART] {fname}")


# Bai 1: Tong thoi gian tre duong theo thang (gio)
df = read_noheader("bai1_month_delay.csv", ["Month", "ArrDelay", "DepDelay"])
if df is not None:
    df = df.sort_values("Month")
    fig, ax = plt.subplots(figsize=(10, 4.2))
    ax.plot(df["Month"], df["ArrDelay"] / 60.0, "-o", label="Tre den (ArrDelay)")
    ax.plot(df["Month"], df["DepDelay"] / 60.0, "-s", label="Tre khoi hanh (DepDelay)")
    ax.set_xticks(range(1, 13))
    ax.set_title("Bai 1 - Tong thoi gian tre duong theo thang (1987-1996)")
    ax.set_xlabel("Thang"); ax.set_ylabel("Tong thoi gian tre (gio)")
    ax.legend(); ax.grid(True, linestyle="--", alpha=0.4)
    save_fig(fig, "thuchanh_bai1_chart.png")

# Bai 3: 5 hang co ArrDelay TB thap nhat
df = read_noheader("bai3_best5_carrier.csv", ["Carrier", "AvgArr", "NFlights"])
if df is not None:
    fig, ax = plt.subplots(figsize=(8, 4.2))
    ax.bar(df["Carrier"], df["AvgArr"], color="#16a34a")
    ax.set_title("Bai 3 - Top 5 hang co ArrDelay trung binh thap nhat (1987-1996)")
    ax.set_xlabel("Hang bay"); ax.set_ylabel("ArrDelay trung binh (phut)")
    ax.grid(axis="y", linestyle="--", alpha=0.4)
    save_fig(fig, "thuchanh_bai3_chart.png")

# Bai 4: Top 10 san bay xuat phat co tong ArrDelay duong cao nhat
df = read_noheader("bai4_top10_origin.csv", ["Origin", "TotArrDelay", "NLate"])
if df is not None:
    df = df.iloc[::-1]
    fig, ax = plt.subplots(figsize=(9, 4.8))
    ax.barh(df["Origin"], df["TotArrDelay"] / 60.0, color="#dc2626")
    ax.set_title("Bai 4 - Top 10 san bay xuat phat co tong ArrDelay cao nhat")
    ax.set_xlabel("Tong thoi gian tre den (gio)"); ax.set_ylabel("San bay (Origin)")
    ax.grid(axis="x", linestyle="--", alpha=0.4)
    save_fig(fig, "thuchanh_bai4_chart.png")

# Bai 5: Ty le chuyen bi tre theo thang
df = read_noheader("bai5_month_delay_rate.csv", ["Month", "NFlights", "DelayPct"])
if df is not None:
    df = df.sort_values("Month")
    fig, ax = plt.subplots(figsize=(10, 4.2))
    ax.plot(df["Month"], df["DelayPct"], "-o", color="#2563eb")
    ax.set_xticks(range(1, 13))
    ax.set_title("Bai 5 - Ty le chuyen bay bi tre theo thang (1987-1996)")
    ax.set_xlabel("Thang"); ax.set_ylabel("Ty le tre (%)")
    ax.grid(True, linestyle="--", alpha=0.4)
    save_fig(fig, "thuchanh_bai5_chart.png")

# BT14: Bieu do cot chong muc do tre theo hang
df = read_noheader("bt14_level_carrier.csv", ["Carrier", "Total", "DG", "TN", "TNa", "PctDG", "PctTN", "PctTNa"])
if df is not None:
    fig, ax = plt.subplots(figsize=(10, 5))
    ax.bar(df["Carrier"], df["PctDG"], label="Dung gio (<=0)", color="#16a34a")
    ax.bar(df["Carrier"], df["PctTN"], bottom=df["PctDG"], label="Tre nhe (1-15p)", color="#f59e0b")
    ax.bar(df["Carrier"], df["PctTNa"], bottom=df["PctDG"] + df["PctTN"], label="Tre nang (>15p)", color="#dc2626")
    ax.set_title("BT14 - Ty le muc do tre theo hang bay (1987-1996)")
    ax.set_xlabel("Hang bay"); ax.set_ylabel("Ty le (%)")
    ax.legend(); ax.grid(axis="y", linestyle="--", alpha=0.3)
    save_fig(fig, "bt14_2.png")

# BT15: Benchmark thoi gian Pig
p15 = os.path.join(csv_dir, "bt15_times.csv")
if os.path.exists(p15):
    df = pd.read_csv(p15)
    fig, ax = plt.subplots(figsize=(9, 4.5))
    ax.barh(df["Case"][::-1], df["ElapsedSec"][::-1], color="#7c3aed")
    ax.set_title("BT15 - Thoi gian thuc thi Pig (local vs MapReduce, default vs parallel=4)")
    ax.set_xlabel("Thoi gian (giay)")
    ax.grid(axis="x", linestyle="--", alpha=0.4)
    save_fig(fig, "bt15_2.png")

# BT16: Tong ArrDelay duong theo nam (gio)
df = read_noheader("bt16_year_delay.csv", ["Year", "Min", "NLate"])
if df is not None:
    df = df.sort_values("Year")
    fig, ax = plt.subplots(figsize=(9, 4.2))
    ax.plot(df["Year"].astype(str), df["Min"] / 60.0, "-o", color="#ea580c")
    ax.set_title("BT16 - Tong thoi gian ArrDelay duong theo nam (1987-1996)")
    ax.set_xlabel("Nam"); ax.set_ylabel("Tong thoi gian tre (gio)")
    ax.grid(True, linestyle="--", alpha=0.4)
    save_fig(fig, "bt16_2.png")

# BT17: Ty le huy chuyen theo thang
df = read_noheader("bt17_month_cancel_rate.csv", ["Month", "Tot", "Canc", "Pct"])
if df is not None:
    df = df.sort_values("Month")
    fig, ax = plt.subplots(figsize=(9, 4.2))
    ax.bar(df["Month"], df["Pct"], color="#e11d48")
    ax.set_xticks(range(1, 13))
    ax.set_title("BT17 - Ty le huy chuyen theo thang (1987-1996)")
    ax.set_xlabel("Thang"); ax.set_ylabel("Ty le huy (%)")
    ax.grid(axis="y", linestyle="--", alpha=0.4)
    save_fig(fig, "bt17_2.png")

# BT18: Top 10 san bay den dong nhat
df = read_noheader("bt18_top10_dest.csv", ["Dest", "NArr"])
if df is not None:
    df = df.iloc[::-1]
    fig, ax = plt.subplots(figsize=(9, 4.8))
    ax.barh(df["Dest"], df["NArr"], color="#0284c7")
    ax.set_title("BT18 - Top 10 san bay den (Dest) dong nhat (1987-1996)")
    ax.set_xlabel("So chuyen ha canh"); ax.set_ylabel("San bay den (Dest)")
    ax.grid(axis="x", linestyle="--", alpha=0.4)
    save_fig(fig, "bt18_2.png")

# BT19: Do tre khoi hanh TB theo gio
df = read_noheader("bt19_hour_dep_delay.csv", ["Hour", "AvgDep", "NF"])
if df is not None:
    df = df.sort_values("Hour")
    fig, ax = plt.subplots(figsize=(10, 4.2))
    ax.plot(df["Hour"], df["AvgDep"], "-o", color="#0d9488")
    ax.set_xticks(range(0, 24))
    ax.set_title("BT19 - Do tre khoi hanh TB (DepDelay) theo gio du kien (0-23)")
    ax.set_xlabel("Gio khoi hanh du kien"); ax.set_ylabel("DepDelay TB (phut)")
    ax.grid(True, linestyle="--", alpha=0.4)
    save_fig(fig, "bt19_2.png")

# BT22: Xu huong ty le tre > 15 phut theo nam
df = read_noheader("bt22_trend_late15.csv", ["Year", "All", "Valid", "Late15", "PctValid", "PctAll"])
if df is not None:
    df = df.sort_values("Year")
    fig, ax = plt.subplots(figsize=(9, 4.2))
    ax.plot(df["Year"].astype(str), df["PctValid"], "-o", label="Mau so = chuyen hop le (bo huy & NA)")
    ax.plot(df["Year"].astype(str), df["PctAll"], "--s", label="Mau so = toan bo ban ghi")
    ax.set_title("BT22 - Xu huong ty le chuyen tre > 15 phut theo nam (1987-1996)")
    ax.set_xlabel("Nam"); ax.set_ylabel("Ty le tre > 15p (%)")
    ax.legend(); ax.grid(True, linestyle="--", alpha=0.4)
    save_fig(fig, "bt22_2.png")
