# Last Harvest Lite — Free Weather Director + Pixel HUD (MIT)

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE.txt)
[![Godot 4.3](https://img.shields.io/badge/Godot-4.3-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![headless checks 27/27](https://img.shields.io/badge/checks-27%2F27%20pass-brightgreen)](tests/lite_smoke.tscn)

**Free, MIT-licensed slice of *Last Harvest — Godot 4 Scarcity Survival Kit*.**

A Godot 4.3 **weather system** kit for 2D pixel-art survival / cozy games: one line changes the sky, the post-FX shader, the particle field and the roof mask.

| Clear | Thunderstorm | Cold snap |
|---|---|---|
| ![Clear skies](docs/clear.png) | ![Thunderstorm](docs/thunderstorm.png) | ![Cold snap](docs/cold_snap.png) |

*Screenshots: the Lite demo scene (`lite_demo.tscn`, 640×360 pixel world rendered at 1920×1080), HUD hidden.*

One line changes the sky:

```gdscript
Weather.transition_to("volcanic_ash", 8.0)
```

Lite gives you the **Weather Director core** — 7 weather profiles, the full post-FX shader (heat haze, fog, frost, ash grain, vignette, lightning flash, under-roof shelter mask), the pixel particle field (rain + splashes, snow, ash, sand, dust, embers), roof masking, and **all 8 pixel HUD widgets** with sample data. What's missing is the Scarcity Systems layer and the 7-day playable demo — those live in the paid kit.

- Engine: **Godot 4.3** (GL Compatibility / WebGL2-safe, pure GDScript, no plugins)
- License: **MIT** (see `LICENSE.txt`) — use it almost any way you like, including in commercial games and modified redistribution.
- Checks: `tests/lite_smoke.tscn` — **27/27 PASS** headless
- Version: **1.2.0** (2026-12-19) — self-contained addon folder + upgrade strip

---

## 30-second quickstart (your own project)

**1 — Copy one folder.** `addons/last_harvest/` into your project's `addons/` folder (code + `data/weather_profiles.json` + HUD art/fonts all inside it).
**2 — Enable the plugin** *Last Harvest - Weather Director* (Project Settings → Plugins) — it adds the `Weather` autoload for you. Manual: add `Weather="*res://addons/last_harvest/weather/weather_director.gd"` to `[autoload]`.
**3 — Paste:**

```gdscript
var rig := LHWeatherRig.new(); add_child(rig)
rig.world.add_child(your_scene)
Weather.bind_rig(rig)
Weather.transition_to("drought", 8.0)
```

### Try the shipped demo

```bash
git clone https://github.com/gigaminkyu/last-harvest-lite.git
cd last-harvest-lite

# run the Lite demo (press keys, or F6 on lite_demo.tscn)
godot --path . res://lite_demo.tscn

# headless checks
godot --headless --path . res://tests/lite_smoke.tscn
# → ==== lite: 27 checks, 0 failed ====
```

> Tested on Godot 4.3 stable, Linux + Web (GL Compatibility). No plugins, no external dependencies.

**Controls:** `1`–`7` switch weather profile (`clear, drought, heatwave, volcanic_ash, cold_snap, storm, recovery`) · `SPACE` next profile · `F1` toggle the live balance panel · `UP/DOWN` select row · `LEFT/RIGHT` adjust value · `ESC` close panel · **`U` opens the full kit page**.

---

## Lite vs Full kit — what the paid upgrade adds

| | Lite (free, MIT) | **Full Kit** ($19.99 → **$14.99** launch sale) |
|---|---|---|
| Weather Director core (`transition_to`, blending, signals) | ✓ | ✓ |
| Weather profiles | 7 | **10** (+ Yellow Dust, Acid Rain, Fog) |
| Post-FX shader, pixel particles, roof masking, `LHWeatherRig` | ✓ | ✓ |
| 8 pixel HUD widgets | ✓ (sample data) | ✓ (wired to live systems) |
| **Scarcity Systems** — food spoilage, water rationing, crop failure, morale/health, 6 crisis events, S–F ending grades, versioned saves | — | ✓ |
| **7-day playable demo** (intro collapse → 3 choices/day → Harvest Report) + 19 audio files (2 BGM, 4 ambience, 13 SFX) | — | ✓ |
| Full diorama art (73 PNGs, 27 icons) | subset | ✓ |
| Docs: ARCHITECTURE, CUSTOMIZE (3 walkthroughs) + 181 checks | Lite README + 27 checks | ✓ |
| 30-second quickstart example scene | (this README) | ✓ `examples/quickstart/` |

**Upgrade:** https://gingko-assets.itch.io/last-harvest-godot4-kit (launch sale **$14.99** with the sale, or `LAUNCH25` on Gumroad: https://lostblood.gumroad.com/l/last-harvest-godot4-kit) · 7-day live demo: https://gigaminkyu.github.io/portfolio/last-harvest-demo/

**Upgrading from Lite is a copy:** buy the Full Kit, copy its `addons/last_harvest/` over your Lite copy (same folder name, same `Weather.*` API — nothing you wrote breaks), then use `LHScarcityDirector`, the 3 extra profiles and the 7-day demo.

---

## What's in Lite

| | Lite (free, MIT) | Full Kit ($19.99) |
|---|---|---|
| Weather Director core (`transition_to`, blending, signals) | ✓ | ✓ |
| Weather profiles | **7** (Clear, Drought, Heatwave, Volcanic Ash, Cold Snap, Storm, Recovery) | **10** (+ Yellow Dust, Acid Rain, Fog) |
| Post-FX shader (all parameters incl. heat haze / fog / frost / roof mask) | ✓ | ✓ |
| Pixel particles (rain, snow, ash, sand, dust, embers — with roof blocking & splashes) | ✓ | ✓ |
| 8 pixel HUD widgets (`ration_stubs`, `calendar_widget`, `spoilage_bar`, `water_gauge`, `wellbeing_widget`, `weather_badge`, `warning_toast`, `balance_panel`) | ✓ (sample data) | ✓ (wired to live systems) |
| Scarcity Systems (food spoilage, water, crops, morale/health, 6 crisis events, ending grades, saves) | — | ✓ |
| 7-day playable demo (intro collapse → 3 choices/day → Harvest Report) + audio | — | ✓ |
| Full diorama art (73 PNGs, 27 icons) + 19 audio files | subset (sky/ground/house + HUD) | ✓ |
| Docs: ARCHITECTURE, CUSTOMIZE (3 walkthroughs), 181 checks | — | ✓ |

**Get the full kit:** https://gingko-assets.itch.io/last-harvest-godot4-kit · Demo: https://gigaminkyu.github.io/portfolio/last-harvest-demo/

---

## Using the Weather Director in your game

```gdscript
# Copy addons/last_harvest/ into your project, enable the plugin (adds the Weather autoload),
# or add this line to project.godot yourself:
#   Weather="*res://addons/last_harvest/weather/weather_director.gd"

var rig := LHWeatherRig.new()
add_child(rig)                                    # 640×360 SubViewport + post-FX
var my_world := Node2D.new()
rig.world.add_child(my_world)                     # put your scene here
rig.set_roof_zones([Rect2(50, 184, 156, 104)])    # rain stops at the roof line
Weather.bind_rig(rig)

Weather.transition_to("drought", 8.0)             # ← one line
Weather.snap_to("storm")                          # instant
Weather.get_current_params()                      # blended snapshot (shader, layers, sun…)
```

No autoload? Own a director node — same API:

```gdscript
var weather := LHWeatherDirector.new()
add_child(weather)
weather.bind_rig(rig)
weather.transition_to("drought", 8.0)
```

Add your own profile to `addons/last_harvest/data/weather_profiles.json` (copy `cold_snap` and edit — see the full kit's CUSTOMIZE guide for every field). Add an icon `addons/last_harvest/ui/art/icons/wx_<id>.png` (16×16) to light up the HUD badge.

### Adding a HUD widget

```gdscript
var w := LHWaterGauge.new()
w.position = Vector2(452, 300)
w.set_water(41.5, 76.0, 8.4)
add_child(w)
```

All widgets are pure `_draw()` `Control`s built on `LHUIKit` (9-slice panels, pixel fonts, bars, icons):

- `LHRationStubs` — 7-day ticket strip: `set_progress(day, total)`
- `LHCalendarWidget` — parchment calendar: `set_day(day, total, weather_id, weather_name)`
- `LHSpoilageBar` — per-food freshness rows: `set_rows(rows)` where a row is `{name, icon, rations, freshness (0..1), storage: "fridge"|"pantry", spoiled: bool}`
- `LHWaterGauge` — well & tank bar: `set_water(water, capacity, daily_demand)` + `pop_delta(text, color)`
- `LHWellbeingWidget` — people ×N + morale/health bars: `set_values(people, morale, health, immediate=false)` + `pop_delta(morale_d, health_d)`
- `LHWeatherBadge` — icon + name + tagline: `set_weather(id, name, tagline, "#rrggbb")`
- `LHWarningToast` — toast stack: `push(text, kind)` (`"warn"`, `"danger"`, `"info"`)
- `LHBalancePanel` — F1 live balance panel: `toggle(target)` where `target` has `get_balance_value(path)` / `set_balance_value(path, value)`

---

## Folder map

```
last-harvest-lite/            (repo root = Godot 4.3 project)
├─ project.godot            Godot 4.3 project (autoload Weather), 640×360
├─ lite_demo.tscn/.gd       demo: 7 profiles, 8 HUD widgets, F1 panel (sample balance target)
├─ lite_backdrop.gd         minimal valley: sky crossfade, sun, clouds, ground lush/dry, house
├─ lite_hint.gd             weather readout + upgrade strip (press U for the full kit page)
├─ lite_balance_target.gd   tiny stand-in target for the F1 panel
├─ addons/last_harvest/     ← SELF-CONTAINED: copy this one folder into your project
│  ├─ plugin.cfg / plugin.gd     optional editor plugin: adds the Weather autoload on enable
│  ├─ lh_util.gd
│  ├─ weather/              weather_director.gd · weather_post.gdshader · weather_particles.gd · weather_rig.gd
│  ├─ ui/                   ui_kit.gd + 8 HUD widgets · art/ (fonts OFL, 9-slice panels, icons)
│  └─ data/weather_profiles.json   7 profiles
├─ art/                     sky/ terrain/ houses/ ui/logo_title.png (demo scene only)
├─ docs/                    screenshots used in this README
├─ tests/lite_smoke.gd/.tscn    27 headless checks
├─ LICENSE.txt              MIT
└─ README.md
```

---

## Links

- 7-day playable demo (browser, full kit): https://gigaminkyu.github.io/portfolio/last-harvest-demo/
- Full kit (10 profiles + Scarcity Systems + 7-day demo): https://gingko-assets.itch.io/last-harvest-godot4-kit · Gumroad (`LAUNCH25`): https://lostblood.gumroad.com/l/last-harvest-godot4-kit
- Lite on itch.io: https://gingko-assets.itch.io/last-harvest-lite
- PennyForge hub: https://gigaminkyu.github.io/portfolio/pennyforge/

---

## License (MIT) in one line

Use, copy, modify, merge, publish, distribute, sublicense and sell — just keep the copyright + license notice, and don't blame the author. Fonts (Silkscreen, Pixelify Sans) stay under SIL OFL 1.1 (`addons/last_harvest/ui/art/OFL.txt`).

**AI disclosure:** code, art and docs in Lite were produced with generative AI assistance. No third-party copyrighted assets are included.

*Last Harvest Lite v1.2.0 · PennyForge · 2026-12-19*
