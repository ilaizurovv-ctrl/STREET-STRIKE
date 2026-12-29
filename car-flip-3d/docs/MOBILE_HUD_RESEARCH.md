# Mobile HUD research for STREET STRIKE

Research date: 2026-12-29
Target project: Godot 4.3, Android, landscape, 3D used-car trading simulator.

## Decision

Build a custom STREET STRIKE HUD in native Godot Controls. Reuse only small, compatible open-source input components after checking their engine requirements and license. Do not copy a complete game's UI or assets.

## Shortlist

### 1. JoenTNT/godot_thumbstick_addon — recommended for the movement stick
- https://github.com/JoenTNT/godot_thumbstick_addon
- MIT license.
- Godot 4 / Android / mobile plugin; single-script virtual joystick, static/dynamic/follow modes.
- Good fit for the lower-left movement control.
- Before integrating, pin a commit and inspect the addon source in Godot 4.3. The current prototype already has touch buttons, so this is a targeted replacement, not a mandatory dependency.

### 2. HubbleCommand/mobile_controls — useful reference for multi-touch gestures
- https://github.com/HubbleCommand/mobile_controls
- Godot 4.x mobile controls and screen-gesture detector; includes floating joystick and pan/rotate/scale gesture support.
- Useful for the right-side camera-look zone and simultaneous touch input.
- Check the bundled Kenney sample texture attribution/license before reusing art.

### 3. MarcoFazioRandom/Virtual-Joystick-Godot — simple fallback
- https://github.com/MarcoFazioRandom/Virtual-Joystick-Godot
- Straightforward touchscreen joystick with fixed/dynamic/following modes and input-action support.
- Suitable as a lightweight alternative if the first addon proves incompatible.

### 4. thruthesky/gohud — strong UI toolkit, but NOT compatible with this branch yet
- https://github.com/thruthesky/gohud
- MIT, large collection of HUDs, menus, dialogs, joystick, icons, responsive layouts and themes.
- Current README requires Godot 4.7+ and notes use of APIs introduced after 4.3. The current project is Godot 4.3, so do not import it into this branch unless the engine is upgraded and the whole project is regression-tested.

### 5. PanterGameY/Nuetras-Tierra — driving-HUD reference, not a dependency
- https://github.com/PanterGameY/Nuetras-Tierra
- Godot driving simulator with mobile UI, steering/pedal controls, gear selector and speedometer.
- MIT license shown by GitHub.
- Small/low-visibility repository; inspect quality and assets before copying anything. Use as a design reference only.

## STREET STRIKE target layout

- Top-left: circular minimap + compass.
- Beside minimap: cash, bank balance, debt and player level.
- Top-right: promo, achievements, settings and pause/menu buttons.
- Left-middle: current mission card.
- Right edge: camera, enter/exit vehicle and interact buttons.
- Bottom-left: virtual movement joystick while on foot; steering wheel/left-right steering while driving.
- Bottom-centre: speedometer, fuel and gear.
- Bottom-right: accelerator and brake.
- All controls must use anchors/relative sizing, safe margins and large touch targets; hide on-screen controls on desktop where appropriate.

## Integration rules

1. Keep the HUD separate from gameplay/economy logic; connect buttons to existing functions.
2. Keep the project on Godot 4.3 until an engine upgrade is explicitly planned.
3. Do not import art or code without checking its license and source.
4. Test multitouch (move + camera + action button), 16:9 and tall phone aspect ratios, safe areas, and desktop keyboard/mouse.
5. This research document does not claim that any addon has been integrated or tested in the project.
