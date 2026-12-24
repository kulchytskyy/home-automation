#!/bin/bash

# Called by mqtt-launcher. Moves the valve in the background, so other MQTT
# commands (heater, shutters) do not wait for the 30 second move.

DIR=$(cd "$(dirname "$0")" && pwd)

case "$1" in
	dhw|house) ;;
	*) echo "Usage: $0 dhw|house"; exit 1 ;;
esac

setsid bash "$DIR/to_$1.sh" </dev/null >/dev/null 2>&1 &
