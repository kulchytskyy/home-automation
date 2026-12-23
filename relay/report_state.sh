#!/bin/bash

# Report the real boiler and radiator relay states to MQTT after a reboot.
# Read-only for the relays: it never switches anything.

DIR=$(cd "$(dirname "$0")" && pwd)
MAX_TRIES=${MAX_TRIES:-30}
RETRY_DELAY=${RETRY_DELAY:-10}

report() {
	source "$DIR/$1/pins.sh"

	for (( try = 1; try <= MAX_TRIES; try++ )); do
		# Read the pin again on every try, it may have been switched meanwhile
		pin=$(pinctrl get "$PIN")
		if [[ "$pin" =~ ^\ *$PIN:\ +op\  ]]; then
			state=$("$DIR/../mqtt/pin_state.sh" "$PIN" "$ENABLED_VALUE")
		elif [[ "$pin" =~ ^\ *$PIN:\  ]]; then
			# Not an output since boot: the Pi is not switching this relay on
			state=off
		else
			state=""
		fi

		if [[ -n "$state" ]] && timeout 10 "$DIR/../mqtt/mqtt.sh" "$TOPIC/state" "$state"; then
			echo "$(date) $TOPIC: reported $state ($pin)"
			return 0
		fi
		(( try < MAX_TRIES )) && sleep "$RETRY_DELAY"
	done

	echo "$(date) $TOPIC: could not report state after $MAX_TRIES tries"
	return 1
}

# Run each in its own subshell, so one failing does not stop the other
rc=0
( report dhw_electric_heater ) || rc=1
( report radiator ) || rc=1
exit $rc
