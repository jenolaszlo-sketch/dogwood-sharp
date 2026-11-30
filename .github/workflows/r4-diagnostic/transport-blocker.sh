#!/usr/bin/env bash
echo "DIAGNOSTIC_TRANSPORT_ATTEMPT: $*" > "$R4_TRANSPORT_MARKER"
exit 77