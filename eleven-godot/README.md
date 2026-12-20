# Volleyo Eleven · North Quay

Godot 4.8 • 5v5 arcade football • one player vs CPU • 2 × 90 seconds.

Windows x64: extract the zip and run VolleyoEleven.exe. Web: use a modern desktop browser with WebGL 2, sound and keyboard. The game opens on the line-up: browse the whole cast, pick Gull, Troll, Inky or The King to lead, and press Enter or A to kick off. Your pick takes the kick-off and is the one you control first after every restart. Bucket looks after the goal and the red team can only be looked at. Enter or A also continues after half-time and plays again.

You play in yellow and always attack up the screen. Use direction to pick a pass or steer a shot. Hold shoot to build power and release to fire. Rebounds stay live. Keepers play automatically.

| Action | Keyboard | Xbox |
| --- | --- | --- |
| Move / browse the line-up | WASD or arrows | Left stick or D-pad |
| Sprint | Shift | RT or RB |
| Pass / change defender | Space | A |
| Shoot / tackle | J | B |
| Cross / slide | K | X |
| Skill | L | Y |
| Pause / controls | Esc | Start |
| New line-up, from pause or full time | L | Y |
| Mute | M | View |
| Fullscreen (desktop) | F11 | |

Gull dashes past defenders. The Troll charges through opponents. Inky snatches nearby balls. The King jumps over tackles. Watch the cooldown at bottom left. The figures on the cards in the line-up are the real ones from match.gd, apart from the last bar, which is a joke. Bucket guards the goal.

## Rebuild

Open project.godot in Godot 4.8 standard. Install matching release templates. Run in this directory:

    godot --headless --editor --quit
    godot --headless -s tests/test_match.gd
    godot --headless -s tests/test_flow.gd
    godot --headless -s tests/test_pad.gd
    godot --headless -s tests/test_select.gd
    godot --headless -s tests/test_figure.gd
    godot --headless -s tests/test_roster.gd
    godot --headless -s tests/test_run.gd
    godot --headless -s tests/test_setup.gd
    godot --headless -s tests/test_stats.gd
    godot --headless -s tests/test_pacing.gd
    godot --headless -s tests/test_upgrades.gd
    godot --headless -s tests/test_controls.gd
    godot --headless -s tests/test_chameleon.gd
    godot --headless -s tests/test_finish.gd
    godot --headless -s tests/test_weather.gd
    godot --headless -s tests/test_handling.gd
    godot --headless -s tests/test_agent_bill.gd
    mkdir -p ../builds/win ../builds/web
    godot --headless --export-release Windows
    godot --headless --export-release Web

For Pages copy the web export to an empty public/quay directory, then run python3 preview.py ../public/quay to split the engine into compressed parts. Serve over HTTP. The preview lives on a branch separate from production. Include GODOT-LICENSE.txt with builds. Third-party engine notices at https://godotengine.org/license/

Prototype scope: offline single match. No lobby, career, upgrades or saved progress. Test passing under pressure, camera on turnovers and whether you want a rematch.
