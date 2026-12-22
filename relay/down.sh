#!/bin/bash

DIR=$(dirname "$0")

source $DIR/../config.sh
if [ -f $DIR/config.sh ]; then
	source $DIR/config.sh
fi
source $DIR/pins.sh

bash $DIR/../run_multiplexer.sh $DOWN_PIN

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &> /dev/null && pwd)
SHUTTER_NAME=$(basename "$SCRIPT_DIR")
echo "shutter name: $SHUTTER_NAME"
$($DIR/../../mqtt/mqtt.sh "shutter/$SHUTTER_NAME/state" "closed")
 
