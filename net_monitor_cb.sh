#!/bin/sh
#
# Copyright (c) 2024, Qualcomm Innovation Center, Inc. All rights reserved.
# SPDX-License-Identifier: ISC 
#

voip_state=0

voip_enable=$(expr "$(grep voip_enable /etc/omci/omcienv.xml)" : '.*<voip_enable>\([0-9]\)</voip_enable>.*')
if [ "$voip_enable" = "9" ];then
	lpass=$(ls /proc/device-tree/soc@0 | grep lpass)
	pcm_lb=$(ls /proc/device-tree/soc@0 | grep pcm_lb)
	lpass_status=
	pcm_lb_status=

	[ "$lpass" != "" ] && lpass_status=$(cat /proc/device-tree/soc@0/$lpass/status | grep "ok")
	[ "$pcm_lb" != "" ] && pcm_lb_status=$(cat /proc/device-tree/soc@0/$pcm_lb/status  | grep "ok")

	if [ "$lpass_status" != "" -a "$pcm_lb_status" != "" ];then
		voip_state=1
	fi
elif [ "$voip_enable" = "1" ];then
	voip_state=1
fi

#echo "All info:TYPE:$type; IFNAME:$ifname; IPADDR:$ipaddr; LINK:$link" > /dev/console
case $type in
	NEWADDR)	echo "newaddr $ifname $ipaddr"
			if [ "$voip_state" = "1" ]; then
				exec /etc/omci/script/pots/omci_voip.sh device_change "$type" "$ifname" "$ipaddr"
			fi
	;;
	DELADDR)	echo "deladdr $ifname";;
	DELLINK)	echo "dellink $ifname";;
	NEWLINK)	echo "newlink $ifname $link"
			if [ "$voip_state" = "1" ]; then
				exec /etc/omci/script/pots/omci_voip.sh device_change "$type" "$ifname" "$ipaddr"
			fi

			if [ -d /proc/pon ]; then	# hermosa only
				if [ "$type" = "NEWLINK" -a "$link" = "up" ]; then
					pon_uni_mode=$(fw_printenv -n pon_uni_mode 2>/dev/null)
					if [ -z "$pon_uni_mode" ]; then
						pon_uni_mode="single"
					fi

					if [ "$pon_uni_mode" = "single" -o "$pon_uni_mode" = "single_auto" ]; then
						interfaces="$(iw dev | while read a b; do [ "$a" = Interface ] && echo "$b"; done)"
						for wnetdev in $interfaces; do
							if [ "$wnetdev" = "$ifname" ]; then	
								omci -c "bt ou classf"
								FUNC=sw_path_env /etc/omci/script/misc/sw_path_env.sh
							fi
						done
					fi
				fi
			fi
	;;
	*)			echo "error type";;
esac
