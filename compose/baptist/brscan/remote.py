#!/usr/bin/python3
"""Nimmt Scan-Aufträge per MQTT an und meldet das Ergebnis an Home Assistant."""
import json
import os
import queue

import paho.mqtt.client as mqtt

import scan

CMD, STATUS, AVAILABLE = "brscan/cmd", "brscan/status", "brscan/available"
jobs = queue.Queue(maxsize=1)


def on_connect(client, userdata, flags, reason, properties):
    print(f"mqtt: {reason}", flush=True)
    if reason.is_failure:
        return
    client.subscribe(CMD)
    client.publish("homeassistant/sensor/brscan_status/config", json.dumps({
        "name": "Letzter Scan",
        "unique_id": "brscan_status",
        "state_topic": STATUS,
        "value_template": "{{ value_json.text }}",
        "json_attributes_topic": STATUS,
        "availability_topic": AVAILABLE,
        "icon": "mdi:scanner",
        "device": {"identifiers": ["brscan"], "name": "Scanner", "manufacturer": "Brother",
                   "model": "MFC-L2710DN"},
    }), retain=True)
    client.publish(AVAILABLE, "online", retain=True)


def report(client, state, text):
    print(f"scan: {state}: {text}", flush=True)
    client.publish(STATUS, json.dumps({"state": state, "text": text}), retain=True)


def on_message(client, userdata, message):
    if message.retain:  # alte Aufträge nie nachholen
        return
    try:
        job = json.loads(message.payload)
        target, mode = str(job["target"]), str(job.get("mode", "gray"))
    except (ValueError, KeyError, TypeError):
        report(client, "error", "Auftrag nicht lesbar")
        return
    try:
        jobs.put_nowait((target, mode))
    except queue.Full:
        report(client, "busy", "Es läuft schon ein Scan")


def main():
    with open("/run/secrets/scanner-mqtt-password", encoding="utf-8") as handle:
        password = handle.read().strip()
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id="brscan-remote")
    client.username_pw_set(os.environ["MQTT_USER"], password)
    client.will_set(AVAILABLE, "offline", retain=True)
    client.on_connect = on_connect
    client.on_message = on_message
    client.connect_async(os.environ["MQTT_HOST"], 1883)
    client.loop_start()
    while True:
        target, mode = jobs.get()
        report(client, "running", f"Scanne für {target}")
        report(client, *scan.run(target, mode))


if __name__ == "__main__":
    main()
