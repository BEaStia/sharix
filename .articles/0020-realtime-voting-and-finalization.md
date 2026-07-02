# Realtime voting and finalization

TASK-0020 closes the next live-game seam after timers: the room now carries voting, round completion, and final agreement flows through the same backend-driven state machine.

What changed:

- the room page now renders vote actions for current-round collaborations;
- the engine returns round transition metadata after the last vote in a round;
- websocket broadcasts now carry event metadata for round completion and final round start;
- the final round has a proposal form and a sign-agreement form tied to backend rules;
- signed agreements are included in the room snapshot so reconnect restores the final-state view.

This keeps the browser as a live reflection of the backend game state instead of a second rules engine.

The next handoff is TASK-0021: reconnect handling and moderator controls.
