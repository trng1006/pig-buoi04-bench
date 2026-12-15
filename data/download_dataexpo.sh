#!/usr/bin/env bash
set -euo pipefail

# Data Expo 2009 (Harvard Dataverse doi:10.7910/DVN/HG7NV7)
# Usage:
#   download_dataexpo.sh fetch               -> parallel download 12 .csv.bz2 + carriers.csv into data/bz2/
#   download_dataexpo.sh load_hdfs 10y       -> decompress & put 1987-1996 to HDFS /dataexpo (+ local 1987.csv)
#   download_dataexpo.sh load_hdfs 10y_plus  -> also put 2004, 2008 to /dataexpo_extra & carriers.csv to /dataexpo

CMD="${1:-fetch}"
MODE="${2:-10y}"
BZ_DIR="${BZ_DIR:-/workspace/data/bz2}"
LOCAL_DIR="/home/hadoopuser/Desktop"
mkdir -p "$BZ_DIR"

fetch_all() {
  mkdir -p "$BZ_DIR"
  cat <<'EOF' | xargs -P 4 -n 2 bash -c '
    yr="$1"; fid="$2"; out="'"$BZ_DIR"'/${yr}.csv.bz2"
    if [ ! -s "$out" ]; then
      echo "[FETCH] ${yr}.csv.bz2 (ID ${fid})..."
      curl -fSL --retry 5 --retry-delay 3 "https://dataverse.harvard.edu/api/access/datafile/${fid}" -o "$out.tmp"
      mv "$out.tmp" "$out"
    fi
  ' _
1987 1375005
1988 1375004
1989 1375003
1990 1375002
1991 1375001
1992 1375000
1993 1374999
1994 1374998
1995 1374997
1996 1374996
2004 1374925
2008 1374917
EOF

  if [ ! -s "$BZ_DIR/carriers.csv" ]; then
    echo "[FETCH] carriers.csv (ID 1374931)..."
    curl -fSL --retry 5 --retry-delay 3 "https://dataverse.harvard.edu/api/access/datafile/1374931" -o "$BZ_DIR/carriers_raw.csv"
    python3 - "$BZ_DIR/carriers_raw.csv" "$BZ_DIR/carriers.csv" <<'PY'
import csv, re, sys
with open(sys.argv[1], "r", encoding="utf-8", errors="replace", newline="") as fin, \
     open(sys.argv[2], "w", encoding="utf-8", newline="") as fout:
    for row in csv.reader(fin):
        if len(row) >= 2:
            code = re.sub(r"\s+", " ", row[0]).strip().replace(",", "")
            desc = re.sub(r"\s+", " ", row[1]).strip().replace(",", " -")
            fout.write(f"{code},{desc}\n")
PY
    rm -f "$BZ_DIR/carriers_raw.csv"
  fi
  ls -lh "$BZ_DIR"
}

load_hdfs() {
  mkdir -p "$LOCAL_DIR"
  hdfs dfs -mkdir -p /dataexpo

  # 1987 kept locally too for pig -x local (BT01, BT15a)
  lbzip2 -dc "$BZ_DIR/1987.csv.bz2" > "$LOCAL_DIR/1987.csv"
  hdfs dfs -put -f "$LOCAL_DIR/1987.csv" /dataexpo/1987.csv

  if [ "$MODE" != "1y" ]; then
    printf "%s\n" 1988 1989 1990 1991 1992 1993 1994 1995 1996 | xargs -P 4 -I{} bash -c '
      lbzip2 -dc "'"$BZ_DIR"'/{}.csv.bz2" | hdfs dfs -put -f - "/dataexpo/{}.csv"
    '
  fi

  if [ "$MODE" = "10y_carriers" ] || [ "$MODE" = "10y_plus" ]; then
    cp -f "$BZ_DIR/carriers.csv" "$LOCAL_DIR/carriers.csv"
    hdfs dfs -put -f "$BZ_DIR/carriers.csv" /dataexpo/carriers.csv
  fi

  if [ "$MODE" = "10y_plus" ]; then
    hdfs dfs -mkdir -p /dataexpo_extra
    printf "%s\n" 2004 2008 | xargs -P 2 -I{} bash -c '
      lbzip2 -dc "'"$BZ_DIR"'/{}.csv.bz2" | hdfs dfs -put -f - "/dataexpo_extra/{}.csv"
    '
  fi

  hdfs dfs -ls /dataexpo
  hdfs dfs -du -h /dataexpo
}

case "$CMD" in
  fetch) fetch_all ;;
  load_hdfs) load_hdfs ;;
  *) echo "Unknown command: $CMD"; exit 1 ;;
esac
