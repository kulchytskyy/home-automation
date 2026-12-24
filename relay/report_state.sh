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

# The valve has no position sensor: report the saved position, and motor idle
report_valve() {
	source "$DIR/wood_boiler_valve/pins.sh"
	exec 8>/var/lock/relay.dhw.move.lck

	for (( try = 1; try <= MAX_TRIES; try++ )); do
		# Holding the lock means no move is running
		if flock -w 60 8; then
			case "$(cat /var/ha/boiler/dhw)" in
				WATER) state=dhw ;;
				HOUSE) state=house ;;
				*) echo "$(date) $TOPIC: no saved position"; return 1 ;;
			esac
			if timeout 10 "$DIR/../mqtt/mqtt.sh" "$TOPIC/state" "$state" && timeout 10 "$DIR/../mqtt/mqtt.sh" "$TOPIC/motor/state" idle; then
				echo "$(date) $TOPIC: reported $state, motor idle"
				return 0
			fi
			flock -u 8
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
( report_valve ) || rc=1
exit $rc
