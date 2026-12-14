#!/bin/bash
# On the Linux test machine: starts the throwaway Mosquitto of ~/Github/GMMQTT_broker on loopback only, runs the demo's
# autotest in the visible desktop (lxrun, from a build copied to ~/run/gmmqtt), then stops the broker again.
#     bash gmmqtt_test_linux.sh </dev/null
# Broker: cJSON and Mosquitto built with gcc from the sources listed in tools/broker/build_broker.sh, with Ubuntu's own
# libssl-dev in place of the static OpenSSL.
BROKER="${GMMQTT_BROKER_DIR:-$HOME/Github/GMMQTT_broker}"
SAVE="$HOME/.config/GMMQTT_Demo"
mkdir -p "$SAVE"
trap 'bash "$BROKER/server.sh" stop; rm -rf "$SAVE"/gmmqtt_autotest_client.key' EXIT
GMMQTT_BIND=127.0.0.1 bash "$BROKER/server.sh" start
# lxrun deletes *autotest* in the save folder first: put the certificates there just after that
( sleep 2; cp "$BROKER/certs/ca.crt" "$SAVE/gmmqtt_autotest_ca.crt"; cp "$BROKER/certs/client.crt" "$SAVE/gmmqtt_autotest_client.crt"
  cp "$BROKER/certs/client.key" "$SAVE/gmmqtt_autotest_client.key" ) &
lxrun gmmqtt GMMQTT_AUTOTEST=1 GMMQTT_HOST=127.0.0.1 GMMQTT_TCP=1883 GMMQTT_AUTH=1884 GMMQTT_USER=gmmqtt_test \
    GMMQTT_PASSWORD="$(cat "$BROKER/password")" GMMQTT_TLS=8883 GMMQTT_MTLS=8884 GMMQTT_WS=9101 GMMQTT_WSS=9543
