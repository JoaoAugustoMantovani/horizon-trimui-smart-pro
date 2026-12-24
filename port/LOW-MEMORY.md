# Low-memory update for an existing CrossMix installation

Extract the ZIP on your computer. Copy its `Data` folder to the root of the microSD card and let the file manager replace matching port files. Open **PORTS → Horizon TrimUI** and load your existing world.

The launcher applies the new configuration limits once. It keeps the previous option files as `game/options.txt.before-low-memory` and `game/horizon-graphics.txt.before-low-memory`. The profile uses a simulation distance of 2 chunks, one chunk update per frame, a 128 KiB upload budget, a HUD atlas limited to 4096 pixels per side and a smaller panorama, and simpler terrain shaders. The earlier 3072-pixel atlas limit caused startup to fail with the default 26.3 textures. This update also applies to installations where the configuration limits were already applied.

Walk through the same area for several minutes when comparing results. The launcher samples game RAM, available system RAM, and remaining swap together. The console still needs to validate this profile. Collect `Data/ports/horizon-trimui/logs/game.log` after the test.
