#!/bin/bash
# v16 performance tests: ./run.sh   (./run.sh --dims after changing the block monsters; LUAU=/path/to/luau to override)
exec python3 "$(cd "$(dirname "$0")" && pwd)/run.py" "$@"
