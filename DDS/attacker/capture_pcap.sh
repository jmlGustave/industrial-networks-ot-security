#!/bin/bash
source /opt/ros/humble/setup.bash

# 1. Suscribirse en segundo plano para recibir los datos DDS en este contenedor
ros2 topic echo /inspection/piece_status > /dev/null 2>&1 &
PID_ECHO=$!

# 2. Capturar trafico UDP (modo ataque o modo normal)
if [ "$1" = "attack" ]; then
    tcpdump -i eth0 -nn -w /pcaps/02_dds_attack_traffic.pcapng udp &
    PID_TCPDUMP=$!
    sleep 2
    bash /app/attacker/discover_and_sniff.sh
    sleep 2
else
    tcpdump -i eth0 -nn -w /pcaps/01_dds_normal_traffic.pcapng udp &
    PID_TCPDUMP=$!
    sleep 15
fi

# 3. Detener tcpdump limpiamente (SIGINT guarda el PCAP) y cerrar suscripcion
kill -INT $PID_TCPDUMP
kill $PID_ECHO
wait $PID_TCPDUMP
