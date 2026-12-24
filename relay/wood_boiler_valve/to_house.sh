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

echo "`date -u` Switching to house heating" | tee -a $LOGFILE

if [[ `cat /var/ha/boiler/dhw` == "HOUSE" ]]; then
        echo "Already heating house" | tee -a $LOGFILE
	timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/state" house
        exit
fi


echo "HOUSE" > /var/ha/boiler/dhw
timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/state" house

# Home Assistant disables the control while the motor is running
motor() { timeout 10 $DIR/../../mqtt/mqtt.sh "$TOPIC/motor/state" $1; }
trap "motor idle" EXIT
motor moving

bash $DIR/../run.sh $DOWN_PIN $UP_PIN
