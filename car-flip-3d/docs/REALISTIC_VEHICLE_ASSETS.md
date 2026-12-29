# Realistic vehicle asset research

Research date: 2026-12-29. Target runtime: Godot 4.3, Android landscape.

The current procedural cars are only greybox placeholders. These are the strongest openly documented candidates found on GitHub and related asset pages. Do not copy Blender generator scripts into the game: the vehicle model files have their own licensing terms.

## Primary fleet candidate: mcfletch/blender-vehicles

Repository: https://github.com/mcfletch/blender-vehicles

- The repository README documents 13 distinct GLB vehicles: compact84, hatch79, sedan76, saloon68, evsedan24, suv90, wagon79, coupe50, coupe72, muscle68, roadster66, cargovan75 and fullvan75.
- Each vehicle has a fully modelled cabin, dashboard, seats, underside, steering wheel, doors and wheels.
- The GLBs include four LOD levels. The README lists roughly 4.6k–7.6k triangles at the far LOD and 24k–42k at the next LOD, but 269k–422k at the highest detail.
- The author explicitly dedicates exported car models and embedded textures to CC0 1.0. The Blender generation scripts are GPL-3.0-or-later; only the exported models should be considered for game integration.
- Individual GLBs are approximately 11–16 MB. This is a strong desktop-quality fleet candidate, but the highest LOD and texture memory need profiling on Android. Use LODs and consider texture compression before shipping.
- The README also documents OMI_seat metadata for driver/passenger seating positions and a vehicle manifest naming wheels, doors, steering wheel, lamps, gauge needles and paint material. Integration should inspect actual GLB node names and extras before wiring controls.

## Detailed showcase car: JaronKBragg7337/spectral-gt-rs

Repository: https://github.com/JaronKBragg7337/spectral-gt-rs

- Includes a 4.69 MB game-ready GLB and editable Blender source.
- The README documents separate body panels, glass, aero/trim, wheels/brakes, cockpit and lights.
- Cockpit details include seats, bolsters, belts, steering wheel, gauge/display stack, vents, tunnel, shifter and door accents.
- Four animation clips are listed: door ping-pong, hood service ping-pong and steering input ping-pong.
- The repository declares the original model and source under CC0 1.0.
- The asset is a sports-car showcase, not a complete varied used-car fleet. Inspect axis/origin and node names on import; author notes the front faces +X.

## Additional model sources

- 3DAssets.dev Car Park and Road Vehicle Fleet: https://3dassets.dev/assets/car-park-and-road-vehicle-fleet-executive-saloon-4895d629 — the executive saloon page documents CC0, ~31k triangles, GLB and door/bonnet/boot/steering/wheel animations. Related hatchback and SUV assets are also listed in the same fleet.
- Vinish premium vehicles: https://vinish.dev/free-3d-models/premium-vehicles — GLB vehicle models with full interiors, engine bays, opening doors/bonnet/boot, LODs and collision shapes; CC BY 4.0, so include attribution and preserve per-model credit.
- Kenney Car Kit: https://kenney.nl/assets/car-kit — useful lightweight CC0 fallback, but stylized/low-poly rather than photorealistic.

## Integration decision

1. Use the blender-vehicles CC0 fleet as the main used-car-market catalogue, starting with compact84, hatch79, sedan76, evsedan24 and suv90. This gives recognisably different vehicle classes and actual cabins.
2. Use spectral-gt-rs as a premium/sports-car listing and a visual benchmark for cockpit quality.
3. Keep the existing procedural car as a temporary fallback until imported GLBs are checked in Godot 4.3.
4. On import, verify scale, forward axis, origin, transparent glass, material compatibility, node names, LOD behaviour and collision. Connect steering and wheel rotation to the actual nodes; don't animate duplicate placeholder wheels over the imported geometry.
5. Profile draw calls, mesh memory and texture memory on a representative Android device. The large high-detail LODs may need reduced textures/mesh simplification for mobile.
6. Only after asset validation, replace the current procedural cabin and mannequin with the imported cabin and a properly rigged seated character. A car model with a cabin does not automatically include a driver.

## Important status

This document is a source/compatibility shortlist, not a claim that assets have already been imported. Binary GLB files still need to be downloaded and committed to this project, then tested in the Godot editor and on Android. The GitHub text-file workflow used for source edits cannot itself verify a binary model's visual quality or runtime performance.
