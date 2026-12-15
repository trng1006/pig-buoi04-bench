#!/usr/bin/env bash
set -euo pipefail
service ssh start
exec tail -f /dev/null
