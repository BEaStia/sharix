# Realtime turns and timers

TASK-0019 adds the first live game-clock layer on top of the existing game engine:

- game sessions now store `current_turn_started_at`;
- the engine exposes turn timer metadata in the room payload;
- expired roll/submit actions are rejected on the server;
- ActionCable broadcasts room updates after state changes;
- the web game room subscribes to live updates and renders a countdown.

This keeps the browser as a live view over the backend state machine rather than a second source of truth.

What changed:

- added `GameRoomChannel` and a `GameRoomBroadcaster`;
- introduced `GameRoomSnapshot` so the controller and websocket payloads stay consistent;
- wired broadcasts into join/start/roll/submit/vote/swap/final agreement flows;
- added UI feedback for the current turn timer and state banners;
- added timer-focused specs for engine validation, room payloads, and broadcasts.

The next handoff is TASK-0020: realtime voting and finalization.
