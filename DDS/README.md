# Ciberseguridad Industrial — Escenario DDS / RTPS (ROS 2)

Simulación en Docker de una celda industrial de inspección por visión artificial y clasificación con brazo robótico comunicándose mediante **DDS / RTPS** (ROS 2 Humble con Fast-DDS sobre UDPv4), junto con un nodo atacante infiltrado en la misma subred OT (`172.28.0.0/24`).

## 1. Arquitectura del escenario

| Contenedor | IP (`ot_dds_net`) | Función |
| :--- | :--- | :--- |
| `dds_camera_inspector` | `172.28.0.10` | **Cámara de visión**: inspecciona una pieza cada 3 s y publica su estado (`OK` o `DEFECTIVE`) en el topic `/inspection/piece_status`. |
| `dds_robot_controller` | `172.28.0.20` | **Controlador del robot**: lee `/inspection/piece_status` y clasifica la pieza (paletizar o rechazar) según el parámetro `max_tolerance_mm` (`0.50 mm`). |
| `dds_attacker` | `172.28.0.99` | **Atacante en red OT**: captura tráfico con `tcpdump` y ejecuta el reconocimiento e inyección DDS. |

## 2. Estructura del proyecto

* `compose.yml` y `Dockerfile`: despliegue de la red industrial y los tres contenedores.
* `config/fastdds_udp_only.xml`: fuerza que todo el tráfico RTPS viaje por `UDPv4` (sin memoria compartida) para poder analizarlo en Wireshark.
* `nodes/`: código de la cámara (`camera_inspector.py`) y del robot (`robot_controller.py`).
* `attacker/`: scripts de reconocimiento y ataque (`discover_and_sniff.sh`, `attack_inject_piece.py`) y captura de tráfico (`capture_pcap.sh`).
* `pcaps/`: capturas originales analizadas en la memoria (`01_dds_normal_traffic.pcapng` y `02_dds_attack_traffic.pcapng`).
* `compose.secure.yml` y `security/setup_sros2.sh`: configuración opcional con **SROS2 (DDS-Security)** mediante certificados X.509.

---

## 3. Cómo probar el entorno paso a paso

Situarse dentro de la carpeta `DDS/`:

```bash
cd DDS
```

### Paso 1: Levantar el escenario y ver el tráfico normal
```bash
docker compose up --build -d
docker compose logs -f camera_inspector robot_controller
```
Se verá cómo la cámara envía piezas cada 3 segundos y el robot acepta las válidas (`<= 0.50 mm`) y desvía al rechazo las defectuosas (`2.45 mm`). *(Pulsar `Ctrl+C` para salir de los logs).*

### Paso 2: Ejecutar el reconocimiento y el ataque
En otra terminal (o tras salir de los logs), lanzar el script del atacante:
```bash
docker exec dds_attacker bash /app/attacker/discover_and_sniff.sh
```
Este script realiza dos acciones sobre DDS sin autenticación:
1. **Descubrimiento (MITRE T0842 / T0861)**: descubre automáticamente los nodos, topics y parámetros internos del robot.
2. **Manipulación e inyección (MITRE T0836)**: modifica remotamente `max_tolerance_mm` a `10.0 mm` y `arm_speed_pct` a `100%` en el robot, e inyecta 3 piezas falsas (`P-FAKE-901..903`) suplantando a la cámara.

Para comprobar cómo el robot ha aceptado los cambios y las piezas falsas:
```bash
docker logs --tail 15 dds_robot_controller
```

### Paso 3: Capturar tráfico PCAP (opcional)
En `pcaps/` ya se incluyen las capturas entregadas. Si se desea generar nuevas capturas en `/pcaps`:
```bash
# Captura de operacion normal (15 s)
docker exec dds_attacker bash /app/attacker/capture_pcap.sh normal

# Captura ejecutando el ataque completo
docker exec dds_attacker bash /app/attacker/capture_pcap.sh attack
```
*(En Wireshark se pueden filtrar todos los paquetes del protocolo escribiendo `rtps`).*

### Paso 4: Probar la mitigación con SROS2 / DDS-Security (opcional)
Para desplegar la cámara y el robot con autenticación X.509 y cifrado RTPS activados (dejando fuera al nodo atacante):
```bash
docker compose down
docker compose -f compose.yml -f compose.secure.yml up --build -d
```

### Apagar el escenario
```bash
docker compose down
```
