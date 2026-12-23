#!/bin/bash

DIR=$(dirname "$0")

source ~/.ha_creds
source $DIR/config.sh

# Keep the last state on the broker so Home Assistant has it after a restart
RETAIN=""
[[ "$1" == */state ]] && RETAIN="-r"

mosquitto_pub $RETAIN -h $MQTT_BROKER -u $MQTT_USER -P $MQTT_PASSWORD -t "$1" -m "$2"
