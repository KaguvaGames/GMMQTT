#!/bin/bash
# Throwaway Mosquitto 2.1.2 for GMMQTT's tests (built from source in ~/Github/GMMQTT_broker).
# Copy build_broker.sh and server.sh into the broker folder (~/Github/GMMQTT_broker), then: bash build_broker.sh;
# bash server.sh certs; bash server.sh start. Nothing of it belongs in a game.
#   bash server.sh start|stop|status|certs
# Listeners (all on the LAN):
#   1883 MQTT          anonymous
#   1884 MQTT          user/password (gmmqtt_test / see ./password)
#   8883 MQTT+TLS      anonymous, server cert signed by ./certs/ca.crt
#   8884 MQTT+TLS      client certificate required (./certs/client.crt/.key)
#   9101 MQTT+WS       anonymous (browser tests)
#   9543 MQTT+WSS      anonymous, ./certs
B=$(cd "$(dirname "$0")" && pwd)
M=$B/install/sbin/mosquitto
C=$B/certs
BIND="${GMMQTT_BIND:-}"   # GMMQTT_BIND=127.0.0.1: listen on this machine only (default: every interface)
IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
certs() {
  mkdir -p $C && cd $C
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -keyout ca.key -out ca.crt -subj "/CN=GMMQTT Test CA" 2>/dev/null
  printf "subjectAltName=DNS:localhost,DNS:$(hostname),IP:127.0.0.1,IP:10.0.2.2,IP:%s\nbasicConstraints=CA:FALSE\nextendedKeyUsage=serverAuth\n" "$IP" > server.ext
  openssl req -newkey rsa:2048 -nodes -keyout server.key -out server.csr -subj "/CN=$(hostname)" 2>/dev/null
  openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 3650 -extfile server.ext -out server.crt 2>/dev/null
  printf "basicConstraints=CA:FALSE\nextendedKeyUsage=clientAuth\n" > client.ext
  openssl req -newkey rsa:2048 -nodes -keyout client.key -out client.csr -subj "/CN=gmmqtt-client" 2>/dev/null
  openssl x509 -req -in client.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 3650 -extfile client.ext -out client.crt 2>/dev/null
  chmod 644 *.key
  echo "certs for $IP in $C"
}
case "$1" in
certs) certs ;;
start)
  [ -f $C/ca.crt ] || certs
  if [ ! -f $B/password ]; then LC_ALL=C tr -dc 'a-z0-9' < /dev/urandom | head -c 16 > $B/password; fi
  rm -f $B/passwd; $B/install/bin/mosquitto_passwd -b -c $B/passwd gmmqtt_test "$(cat $B/password)"; chmod 600 $B/passwd
  cat > $B/mosquitto.conf <<CONF
per_listener_settings true
persistence false
log_dest file $B/mosquitto.log
log_type error
log_type warning
log_type notice
log_type information
max_packet_size 1048576
listener 1883 $BIND
allow_anonymous true
listener 1884 $BIND
allow_anonymous false
password_file $B/passwd
listener 8883 $BIND
allow_anonymous true
cafile $C/ca.crt
certfile $C/server.crt
keyfile $C/server.key
listener 8884 $BIND
allow_anonymous true
cafile $C/ca.crt
certfile $C/server.crt
keyfile $C/server.key
require_certificate true
use_identity_as_username true
listener 9101 $BIND
protocol websockets
allow_anonymous true
listener 9543 $BIND
protocol websockets
allow_anonymous true
cafile $C/ca.crt
certfile $C/server.crt
keyfile $C/server.key
CONF
  pkill -f "$M -c" 2>/dev/null; sleep 0.5
  rm -f $B/mosquitto.log
  nohup $M -c $B/mosquitto.conf -d > /dev/null 2>&1
  sleep 1; pgrep -f "$M -c" > /dev/null && echo "running on $IP (1883 1884 8883 8884 9101 9543)" || { echo "failed"; cat $B/mosquitto.log; } ;;
stop) pkill -f "$M -c" && echo stopped || echo "not running" ;;
status) pgrep -fl "$M -c" || echo "not running" ;;
*) echo "usage: $0 start|stop|status|certs" ;;
esac
