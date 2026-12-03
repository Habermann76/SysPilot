#!/usr/bin/env bash
# Herbert-Wiki Bot - Startskript
set -e
cd "$(dirname "$0")"
if [ ! -d venv ]; then
  python3 -m venv venv
  ./venv/bin/pip install -r requirements.txt
fi
exec ./venv/bin/python bot.py
