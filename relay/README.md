# Local AI and two-player play

## AEGIS and warlords

Start with `aegis` in the game terminal. The default `ai off` runs the deterministic co-pilot and two warlords without contacting a model.

To use a local model, start its loopback server and supply its installed model ID. Try `ai ollama llama3.2` or `ai studio local-model`, then run `aegis`. Switch back with `ai off`.

| Mode | Endpoint | Warlord output |
| --- | --- | --- |
| Ollama | `http://localhost:11434/api/chat` | [JSON schema in format](https://docs.ollama.com/capabilities/structured-outputs) |
| LM Studio | `http://localhost:1234/v1/chat/completions` | [JSON schema in response_format](https://lmstudio.ai/docs/developer/openai-compat/structured-output) |

Use a trusted local server and a locally installed model. For browser play, allow the game's exact origin, including its port, in the model server's CORS settings. The browser must permit JSON POSTs and their OPTIONS preflight. Keep both services bound to loopback. Native builds retry IPv4 loopback on a failed connection.

Only game values travel with the prompt. They include the turn, credits, power, unit count and up to five recent entries each from known addresses, alerts and access logs. The client sends no API keys. Advice is plain text. Warlord actions must match [the action schema](../data/warlord_action.schema.json) and target the fictional player core. A four-second timeout, an unavailable server or an invalid answer uses the deterministic strategy.

## Two players on one computer

1. Import the project in Godot 4.8. From the project root, run `godot --headless --path . res://relay/Server.tscn`. The server listens on `127.0.0.1:18743`.
2. Open the local web build in two separate browser profiles so each has its own save. Use trusted players only. The relay has no account authentication.
3. Enter `join <room>` in both terminals with the same hard-to-guess room code. Use 4–32 ASCII letters, digits, hyphens or underscores. The first player can wait up to two minutes.
4. Check `pvp status`, send `pvp say Ready`, then use `pvp raid` to attack. Run `leave` to disconnect. Stop the local server with Ctrl+C.

Only paired players exchange state summaries, short messages, raid sizes and loot results. A raid sends 1–4 units. The relay accepts a single loot reply of 0–500 credits per outstanding attack. It limits each sender to one raid per ten seconds, one message and one loot reply per second, and two state updates per second. Room state is held in memory. Keep the port private and close the relay when finished.

Disconnecting clears the other player's active units and pending raid. Completed raids keep their results. Local saves omit live peer units.

## Local checks

Stop any running relay, then run `godot --headless --path . res://tests/BridgeTest.tscn`. The test starts its own loopback server and two clients, verifies all four event types and checks invalid packets, response validation and timeout fallback. It needs no model or save.

For a complete raid, start the relay as above. In two other terminals run `godot --headless --path . res://tests/PairTest.tscn -- defend` and `godot --headless --path . res://tests/PairTest.tscn -- attack` within ten seconds of each other. The test checks chat, both credit balances, duplicate orders and disconnecting during a counterattack. Expect 1,680 CR for the defender and 2,320 CR for the attacker. Stop the relay after both clients exit.
