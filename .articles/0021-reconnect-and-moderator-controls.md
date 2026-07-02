# Reconnect and moderator controls

TASK-0021 tightens the live room after voting/finalization: players can resync to the latest backend room snapshot, and moderators get explicit controls for kick, ban, and forced advancement.

What changed:

- the room page now shows websocket status and can resync from a REST snapshot endpoint;
- the server exposes a JSON room state endpoint for reconnect/fallback;
- moderators can kick or ban a participant and force turn/round advancement;
- banned partner IDs are persisted on the session so a kicked player cannot instantly rejoin;
- the room snapshot includes blocked partner IDs so reconnect restores the correct view.

This keeps the room usable when sockets drop, while preserving moderator control over the live game state.

The next handoff is whatever comes next in the backlog after stability and operations hardening.
