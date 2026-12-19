# Volleyo Eleven · North Stand 01
Standalone browser playtest, independent of the season save and room service. Serve this directory with Python 3 using "python -m http.server 8080" then open http://localhost:8080/. HTML canvas and plain JS. No Godot export required.

- A · Five tactical possessions against scripted counters. Choose 2–3 players in order. Scout routes change each attack. The last pick shoots automatically.
- B · Ninety seconds, 5v5. First player uses WASD, J pass/switch, K shoot/tackle and Left Shift sprint. Aim up/down while shooting. Second local player uses arrows, comma, period and Right Shift. Online guests use the first layout and attack left. Each person controls one active outfielder and AI teammates support. Keep the host tab focused.
- C · Same route puzzle with an increased goal threshold and a timed finish. Tap Shoot or press Space as the marker enters the green.
- Visual studies A–H are separate from game modes. A cartoon sports, B cozy pixel art, C handheld RPG, D combo arcade, E tactical broadcast, F social clubhouse, G anime action, H sunset diorama.

Online B uses PeerJS 1.5.4 (MIT license included, vendored from unpkg) for public signaling and a WebRTC data channel. The host simulates the pitch, the guest sends controls. No accounts, matchmaking, server authority or saved results. Only share invites with trusted friends. Peer connections may expose network addresses to each other. Some networks block this connection. Local versus and CPU play work offline.

Playtest question: Which mode would you play again immediately? Note how long it took to understand the controls, where you felt in control and what felt unfair.
