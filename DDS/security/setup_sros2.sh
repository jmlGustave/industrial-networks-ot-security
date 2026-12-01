#!/bin/bash
set -e
source /opt/ros/humble/setup.bash

# Si ya existen los certificados, no volver a generarlos
if [ -f "/keystore/enclaves/robot_controller/cert.pem" ]; then
    exit 0
fi

# Crear CA X.509 y certificados para camara y robot (el atacante queda fuera)
ros2 security create_keystore /keystore
ros2 security create_enclave /keystore /camera_inspector
ros2 security create_enclave /keystore /robot_controller
