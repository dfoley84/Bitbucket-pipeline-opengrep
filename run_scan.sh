#!/bin/bash

CONFIG_ARGS=""
if [ -n "$OPENGREP_CONFIG" ]; then
  for cfg in $OPENGREP_CONFIG; do
    CONFIG_ARGS="$CONFIG_ARGS --config=$cfg"
  done
fi

BASELINE_ARG=""
if [ -n "$BASELINE" ]; then
  BASELINE_ARG="--baseline-commit=${BASELINE}"
fi

opengrep scan \
  $CONFIG_ARGS \
  $BASELINE_ARG \
  --error \
  --quiet \
  --json-output=opengrep-results.json
echo $? > opengrep_exit_code.txt