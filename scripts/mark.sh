#!/usr/bin/env bash
# Поставить метку сценария в state/scenarios.log: scripts/mark.sh "что делаем"
. "$(dirname "$0")/env.sh"; mark "${1:?метка}"; tail -1 "$STATE_DIR/scenarios.log"
