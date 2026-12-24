#!/bin/bash

DIR=$(dirname "$0")
LOGFILE=/var/log/ha/dhw.log

source $DIR/../config.sh
if [ -f $DIR/config.sh ]; then
	source $DIR/config.sh
fi
source $DIR/pins.sh

# One move at a time: wait for a running move to finish before starting another
exec 8>/var/lock/relay.dhw.move.lck
flock -w 60 8 || { echo "`date -u` Valve is busy, giving up" | tee -a $LOGFILE; exit 1; }

echo "`date -u` Switching to water heating" | tee -a $LOGFILE

if [[ `cat /var/ha/boiler/dhw` == "WATER" ]]; then
	echo "Already heating water" | tee -a $LOGFILE
	timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/state" dhw
	exit
fi

echo "WATER" > /var/ha/boiler/dhw
timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/state" dhw

# Home Assistant disables the control while the motor is running
motor() { timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/motor/state" $1; }
trap "motor idle" EXIT
motor moving

bash $DIR/../run.sh $UP_PIN $DOWN_PIN
