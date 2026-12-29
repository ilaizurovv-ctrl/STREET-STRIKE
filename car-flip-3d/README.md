# Car Flip 3D (Android)

A mobile-first 3D used-car flipping game prototype built with Godot 4.

## Current gameplay
- Explore an open-air used-car market with asphalt parking bays, seller canopies, perimeter fencing and market signage.
- Browse six used-car listings with model year, mileage, seller name, asking price and condition.
- Parked cars have collision bodies; vehicle models include windscreen/side glass, mirrors, grille, headlights and tail lamps.
- Inspect engine, body, suspension and interior condition.
- Negotiate up to three discounts, buy vehicles, repair components and resell for a condition-dependent payout.
- Visit the in-game Tinkoff Bank branch to deposit or withdraw cash, take a $5,000 loan (15% flat charge; $5,750 due) and repay it in $1,000 instalments.
- Banking actions require the player to be near the bank building.
- Redesigned mobile HUD with minimap radar (player and car markers), finance panel, mission card, compact top menu, contextual actions and bank dialog.
- Analog virtual joystick with multitouch camera-look zone; keyboard and mouse controls remain available.
- Enter and exit parked cars; vehicles use CharacterBody3D collision and an arcade driving controller with acceleration, braking/reverse, steering, and a live speed readout. Touch controls include held steering, throttle and brake buttons; keyboard uses W/A/S/D. This is an early arcade controller, not yet a full suspension/gearbox simulation.
- A STREET FUEL gas station is built into the market with visible pumps and signage. Each vehicle has a persistent 60-litre tank; fuel is consumed while driving, an empty tank prevents acceleration, and the driver can refuel while stopped near a pump for $2.50 per litre. Fuel level is saved with each vehicle and shown on the driving HUD.
- Vehicle odometers now accumulate real driven distance, update the market listing mileage, and persist the exact kilometre count (including fractional metres) in the local career save. Driving progress, fuel and mileage are autosaved every 10 seconds.
- Each market listing now has a procedural 3D seller NPC with a name tag and distinct clothing colour. Approach the seller and use **ПОГОВОРИТЬ** to hear contextual dialogue about the vehicle, condition, asking price and current negotiation discount. Dialogue cycles through several lines; the existing **ТОРГ** action remains the mechanic that applies price reductions. Seller NPCs now have subtle idle head/arm movement, turn toward the approaching player, and change their gesture state during negotiations.
- Procedural cabin interiors: front bucket seats, dashboard, instrument cluster, center display, steering wheel, gear lever and pedals.
- A seated driver mannequin is visible through alpha-transparent glazing, with hands posed at the steering wheel, articulated legs/feet and a right arm animation that reaches toward the gear lever when the simulated gear changes.
- Switchable chase and cockpit camera views while driving; cockpit view is intended to show the driver rig and gear-shift animation.
- Keyboard controls: WASD to move; right mouse drag to look.

## Open in Godot
1. Install Godot 4.3 or newer.
2. Import `project.godot` from this folder.
3. Press F6/F5 to run the main scene.

## Imported vehicle assets

- The first market listing now checks for `assets/vehicles/spectral_gt_rs_game_ready.glb` and replaces the procedural body/cabin/mannequin with the imported CC0 Spectral GT RS model when the file is present. The collision body and listing label remain part of the gameplay node.
- The model source documents a detailed cockpit, materials, mechanical underbody, and four animation clips. Its source forward axis is +X; the loader rotates it to the project's -Z forward axis.
- GitHub Actions workflow `.github/workflows/import-vehicle-assets.yml` downloads the GLB from the source repository and commits it to this branch. Other listings retain their procedural fallback until additional vehicle models are imported.
- The asset is CC0 1.0 according to its source repository. Source: https://github.com/JaronKBragg7337/spectral-gt-rs

## Android export
The repository now includes an Android ARM64 export preset (`export_presets.cfg`) and a GitHub Actions pipeline (`.github/workflows/build-apk.yml`). On every change to `car-flip-3d/**` on the `car-flip-3d-android` branch, the pipeline installs Godot 4.3, Java 17 and the Android SDK, imports and headlessly starts the project, then exports a debug APK. The APK is uploaded as the `STREET-STRIKE-Android-APK` workflow artifact for 30 days. Run the workflow manually from GitHub Actions when needed. This is a debug-signed installable build, not a Play Store release; a production release should use a private signing keystore and be tested on physical Android devices.

## Remaining production polish
- Profile imported vehicle rendering and validate wheel/steering mappings, touch UI scaling and camera alignment on physical Android devices.
- Add traffic, audio, deeper vehicle physics and additional licensed vehicle assets.
- Prepare a private release keystore and Google Play AAB after device testing.

The Tinkoff Bank name is used as an in-game fictional branch label; this project is not affiliated with or endorsed by Tinkoff.
All original scripts in this folder are MIT-licensed. Third-party assets are not bundled.


## Realistic vehicle asset research

GitHub research shortlist for licensed GLB cars with actual cabins, LODs and moving parts: [docs/REALISTIC_VEHICLE_ASSETS.md](docs/REALISTIC_VEHICLE_ASSETS.md). The leading fleet candidate is mcfletch/blender-vehicles (CC0 exported models, full interiors and four LODs); a detailed CC0 sports-car model is also documented. These binary assets have not yet been imported or runtime-tested.

## Mobile HUD research

The current HUD uses a small native Godot 4.3 implementation rather than a third-party dependency, avoiding version conflicts while keeping the project lightweight. GitHub shortlist and compatibility notes for optional future touch-control addons: [docs/MOBILE_HUD_RESEARCH.md](docs/MOBILE_HUD_RESEARCH.md). The current project targets Godot 4.3; newer UI kits requiring Godot 4.7 are not drop-in compatible.

## Vehicle driving animation

- Procedural fallback vehicles animate wheel rotation from linear speed and steer the front wheels with the driving input; the steering wheel turns with the driver's steering input.
- Imported GLB vehicles are scanned for wheel/tire and steering-wheel nodes by node name so matching model parts can receive the same animation.
- Wheel-node naming and pivot orientation vary between third-party models. The imported asset's node mapping and visual result still require an in-editor Godot check; the current CI validates project import and headless startup only.


## Career save and detailed vehicle inspection

- Career progress is stored locally in `user://street_strike_save.cfg`: cash, bank balance, outstanding loan and each market vehicle's ownership, purchase price, condition and component wear.
- Progress is loaded on startup and saved after purchases, sales, repairs and bank transactions. Career progression adds a three-stage introductory contract (buy, repair, sell), persistent XP, reputation and completed-deal count, with cash rewards for contract milestones. A manual **СОХРАНИТЬ** action is also available in the HUD.
- Component inspection covers engine, body, suspension and interior. Each component has a separate repair action with a cost derived from its condition.
- Procedural cars include a visible engine-bay blockout and trunk compartment with a spare wheel. The door/hood/trunk controls animate the corresponding procedural hinges.
- Imported third-party vehicle models do not yet have verified door/hood/trunk hinge-node bindings. Their panels remain model-dependent; no unsupported claim of animated imported doors is made.
- This is a local single-device save; cloud sync and multiple save slots are not implemented.


## Service center, spare parts and test drives

- A new STREET STRIKE service center is placed at the east side of the market, with a two-post lift, work area and parts counter.
- Spare parts for the engine, body, suspension and interior can be purchased individually. Purchased parts are stored in a persistent local inventory.
- A part can only be installed when the owned vehicle is physically at the service bay. Installation consumes one matching part and restores that component to 100 condition.
- The test-drive action starts a drive in an owned vehicle and tracks driven distance, elapsed time and maximum speed. Exiting the vehicle produces a 0–100 trip score and stores it on the vehicle for the current session.
- The service center and parts shop are represented in the existing action HUD; approach the service building to use the parts counter and lift.


## In-game smartphone (STREET OS)

- A first-person smartphone can be raised/lowered with a tweened hand-and-device animation. On desktop press `P`; on Android tap the `ТЕЛЕФОН` HUD control. The phone can also be dismissed with the on-screen close control.
- Opening the phone animates the player's hand and phone into view, slides the portrait phone interface into the center-right of the landscape display, and subtly tilts the camera down. Closing reverses the motion.
- STREET OS includes quick screens for the nearby market vehicle, cash/bank/loan balances, service-parts inventory, and career status.
- The phone prop follows the active camera, including when the camera is reparented into a vehicle. Gameplay movement and camera-look touch input are suppressed while the phone is open.
- The phone interface is a native Godot Control overlay and the hand/device prop is procedural 3D geometry. It is not a real-world phone integration.
