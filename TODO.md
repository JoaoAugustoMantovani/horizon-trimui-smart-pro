# Next steps

- [ ] Run Horizon Diagnostics from the CrossMix PORTS menu and confirm all three colors appear.
- [ ] Verify events from both analog sticks, the D-pad, A/B/X/Y, shoulder buttons, and Start/Select. Confirm gilrs recognizes the device and the on-screen layout matches the physical controls.
- [ ] Start Horizon with an empty resource folder to check renderer initialization on PowerVR.
- [ ] Prepare resources from a legitimate copy of Minecraft Java Edition 26.3. Create a test world and verify movement, camera controls, saving, and reopening it.
- [ ] Measure initial load time, peak RSS, zram usage, and frame time. If a test fails, locate the last stage in the log and test one change at a time.
- [ ] Test KNULLI or muOS on the same hardware if a CrossMix-specific issue blocks progress.

- [ ] After testing the low-memory profile, run the optional Momawd add-on on the device and compare frame pacing and peak RSS with the same settings and route.

- [ ] Validate the larger HUD atlas on the TrimUI and check peak RSS during world entry.
- [ ] Test a private WebAssembly cache on a CrossMix filesystem that enforces ownership and write permissions before enabling the Momawd add-on on the device.
