#!/bin/bash

NOTIFY=/home/pi/ha/notify/notify.sh

server=192.168.1.1

function is_host_online {
	ping -c2 $1
	status=$( echo $? )
	if [[ $status == 0 ]] ; then
		echo "$1 is online";
                return 1;
	else
		echo "$1 is offline";
                $NOTIFY "No connection to $1. Will reboot";
                /sbin/shutdown -r now
                return 0;
	fi
}

is_host_online $server