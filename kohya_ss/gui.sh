#!/usr/bin/env bash
# Launcher for the Kohya_ss GUI using the pre-built /venv environment.
#
# Kohya_ss v27 replaced gui.sh/setup.sh with gui-uv.sh, but this image keeps a
# compatible wrapper so existing shortcuts and scripts keep working. v28 opens
# the new GUI by default; flags such as --classic are forwarded unchanged.

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR" || exit 1

export VIRTUAL_ENV=/venv
export PATH="/venv/bin:${PATH}"

exec python kohya_gui.py "$@"
