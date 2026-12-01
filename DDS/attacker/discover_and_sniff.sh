#!/bin/bash
source /opt/ros/humble/setup.bash

# Fase 1: Descubrimiento de nodos, topics y parametros (MITRE T0842 y T0861)
ros2 node list
ros2 topic list -t
ros2 param list /robot_controller
ros2 param get /robot_controller max_tolerance_mm
ros2 param get /robot_controller arm_speed_pct

# Fase 2: Modificar parametros e inyectar piezas falsas (MITRE T0836)
python3 /app/attacker/attack_inject_piece.py

# Comprobar los parametros tras el ataque
ros2 param get /robot_controller max_tolerance_mm
ros2 param get /robot_controller arm_speed_pct
