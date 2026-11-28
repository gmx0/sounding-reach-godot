# Sounding Reach

A small, slow 2D real-time strategy game about supplying a winter barge in 90 simulation seconds. Bring **12 crates** to Low Quay. Use trade, territory, or a mix. The clock starts paused; orders can be issued while paused.

- **Click a site's numbered marker** or press **1–4** to inspect. Inspection never places an order.
- **Space** runs or pauses the clock. **Enter** or the main action button confirms the inspected site's order. **R** restarts.
- **Reed Town:** Trade costs 2 credits and delivers 3 crates in 12 seconds. Sign another contract after delivery. The guild stays neutral and keeps the town.
- **Iron Kiln:** Dispatch the patrol (**P** while inspecting the kiln) to hold the ford in 6 seconds. Then explicitly capture for 5 credits; the Iron League turns hostile, the kiln transfers after 13 seconds, and it produces 3 crates every 7 seconds thereafter.
- **Salt Watch:** A neutral neighbor that does not intervene. Credits arrive slowly, one every six seconds.

## Run

Open `project.godot` in Godot **4.6.3** and press F5. To use a Web export, unzip it and serve the folder over HTTP (e.g. `python -m http.server 8000 --bind 127.0.0.1`), then visit the local server in a browser; do not open the HTML using `file://`. No hosted play link is provided.

Run the deterministic gameplay check with `godot --headless --path . --script res://tools/smoke.gd`. It routes input through a Godot viewport and advances rounded simulation time.

This single-map prototype models the garrison and patrol as timed operations. It does not simulate individual soldier combat, counterattacks, or a campaign map. Maps, art, UI and gameplay code are original. No external media or audio. Export preset and engine notices adapted from the prior Bell Foundry prototype; no gameplay copied. Engine/third-party notices are in GODOT_NOTICES.txt.
