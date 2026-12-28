# NEPI Engine Workspace

## Project Overview

NEPI-Engine is an edge-AI and automation software platform for NVIDIA Jetson and embedded systems. This is a ROS 1 (Catkin) workspace organized as a git superproject with multiple submodules.

## Architecture

```
nepi_engine_ws/
├── src/
│   ├── nepi_engine/       # Core engine: nepi_api, nepi_env, nepi_managers, nepi_sdk
│   ├── nepi_drivers/      # Hardware driver interfaces
│   ├── nepi_apps/         # Application collection (app framework)
│   ├── nepi_interfaces/   # Custom ROS messages/services
│   ├── nepi_rui/          # Web-based Resident User Interface (Python backend + React frontend)
│   ├── nepi_ai_frameworks/# AI model framework interfaces
│   ├── nepi_3rd_party/    # Third-party dependencies
│   └── nepi_scripts/      # Automation and utility scripts
└── nepi_setup/            # Deployment and setup documentation/scripts
```

All `src/` subdirectories are independent git submodules tracking the `main` branch.

## Build System

- **Build tool**: catkin (`catkin_make` or `catkin build`)
- **Build scripts**: `build_nepi_code.sh`, `build_nepi_complete.sh`
- **RUI frontend**: Built separately with npm (`build_nepi_rui.sh`)
- **Language**: Primarily Python (ROS nodes), some C++, React/Node.js for RUI

## Key Environment Variables

Set by build scripts:
- `NEPI_USER`, `NEPI_HOME`, `NEPI_DOCKER`, `NEPI_STORAGE`, `NEPI_CONFIG`

## Submodule Workflow

Since all components are submodules, changes to source code must be committed in the submodule repo, then the superproject updated:
```bash
cd src/nepi_engine  # work in submodule
git add . && git commit -m "..."
cd ../..
git add src/nepi_engine && git commit -m "Update submodule"
```

## ROS Package Structure

Each app in `nepi_apps/` follows a consistent layout:
- `scripts/` - ROS node Python scripts
- `api/` - API definitions
- `params/` - Parameter files
- `msg/` / `srv/` - Custom messages/services
- `rui/` - React UI components for that app

## Driver Pattern

Drivers in `nepi_drivers/` implement hardware abstraction layers. Discovery scripts (e.g., `lsx_deepsea_sealite_discovery.py`) auto-detect and configure hardware.

---

## Naming Conventions

Python functions and methods in nepi_api follow this convention:

Public functions and methods:
  snake_case — all lowercase, words separated by underscores.
  Example: goto_tilt_ratio, get_ready_state, publish_status
  These are part of the callable API surface and receive docstrings.

Private functions and methods:
  camelCase — no leading underscore, mixed case.
  Example: initCb, resetCb, publishStatusCb, getPanAdj
  These are internal implementation. No docstrings required.
  Some private methods also carry a leading underscore (_camelCase) for additional
  emphasis, but the underscore is not required — camelCase alone marks a method private.

This convention is the authoritative rule for determining docstring scope
during documentation passes. Any camelCase method (with or without a leading
underscore) is treated as private and does not receive docstrings.

The Cb suffix indicates a ROS callback. Methods with this suffix registered
as ROS subscribers, publishers, or timer callbacks carry rename risk and must
be audited for external call sites before any renaming pass proceeds.

---

## Logging Levels

Diagnostic output, such as dict dumps or per-call "doing X" lines, uses `msg_if.pub_debug` (in node and IF classes) or `logger.log_debug` (in SDK functions), never `warn`. A warn prints on every running system. A debug message prints only when the System Admin page has Debug Mode on, the level set to MED or higher, and a target of ALL or the calling node. When debug is off, the call costs nothing beyond evaluating its arguments, so pass large structures with `data=` rather than `str()`. The full mechanism, including levels, options, namespace targeting and a known drop defect in drivers_mgr, is in src/nepi_engine/CLAUDE.md under "Logging and Debug Output".

---

## MENURIC FRAMEWORK INTEGRATION

This repo uses the Menuric Framework for AI-assisted development governance. The framework adds persistent context, decision tracking, and session continuity across Claude AI and Claude Code sessions.

Framework documents in this repo (located in `src/nepi_claude/`):

- src/nepi_claude/NEPI-LORE.md — Platform philosophy, voice guidelines, design principles, and development standards. Claude reads this before every substantive response.
- src/nepi_claude/NEPI-FORGE.md — Lifecycle stages, release checklists, versioning conventions, and contributor workflow.
- src/nepi_claude/NEPI-CODEX.md — Platform identity, target users, feature set, design decisions, and competitive position.
- src/nepi_claude/NEPI-PROMPT.md — Prompt generation mode instructions. See that file for the full "prompt:" trigger behavior.

For deep pipeline and architecture details, this CLAUDE.md remains the authoritative source. The CODEX and LORE provide the why behind the architecture documented here.


## DECISION LOG

Format: YYYY-MM — Decision — Brief rationale

2026-05 — Added RPi cam3 IDX driver (idx_rpi_cam3) using libcamera/picamera2 stack — CSI camera on RPi5 is not exposed via V4L2 (excluded as pispbe in idx_v4l2 discovery); dedicated driver required

2026-07 — Registry keys on a shared node_if must be domain-unique — register_pubs/subs/services and add_params do a keyed dict.update() on a NodeClassIF's internal registry. When a sub-IF (SettingsIF, SaveDataIF, Transform3DIF, NavPoseIF, image-IFs) shares a device's node_if, a generic key (e.g. status_pub, capabilities_query, disable, reset) silently overwrites the device's or a sibling's entry, orphaning the earlier publisher (topic stays advertised but never publishes; wrong-type publishes are swallowed by a throttled try/except). Fix is to prefix sub-IF keys with the sub-IF domain (settings_, save_data_, transform_, navpose_). The ROS wire name derives from namespace+topic/srv, NOT the key, so key renames are wire-safe — EXCEPT params, where the wire name IS namespace+param-key. Multi-instance IFs (image-IFs) need namespace-derived keys, not a per-class prefix. Sub-IFs currently build their own node_if (node_if=self.node_if is commented out in the device IFs), which also avoids the collision; unique keys keep the shared/un-shared toggle safe either way.

2026-08 — Simulator contract owned by NEPI-core as nepi_app_sim_connector — The generic NEPI-to-simulator contract (SimDeviceIF, api/device_if_sim.py) ships as an app, per the 2026-08-05 division of labor in nepi_drones/docs/SIMULATION_INTERFACE_SPEC.md. The app is simulator-agnostic and hosts one well-known TCP/JSON listener that any simulator's own bridge script dials into; each simulator-specific driver (first: rbx_gazebo) owns its own transport and registers through RBXRobotIF. Simulator discovery matches on device type plus a declared capability — an RBX device whose data_source_description is 'simulator' — never on a simulator's product name, so a new simulator appears in the app's selector by setting one constructor argument. Named nepi_app_sim_connector rather than the spec's app_sim_connector because pkg_name is load-bearing three ways (catkin package, rosrun package, and the Python module for the msg import); the ROS node name stays app_sim_connector. Message/service types (SensorTopicInfo, SimInfo, SimStatus, SimCapabilitiesQuery) live in the app package, not nepi_interfaces — promote both the types and the IF class to nepi_engine/nepi_interfaces only when a second consumer needs the contract. Note that CMakeLists installs api/*.py into nepi_api and rui/*.js flat into nepi_rui's src, so at runtime both already sit beside their siblings; only the source home is app-local, and the RUI basenames share a global namespace across all app packages (a duplicate basename silently overwrites).

2026-09 — RUI build cut 63s to ~26s by env-gated levers, all measured on device, with source maps deliberately kept — `build_nepi_rui.sh` exports three overridable defaults before `npm run build`, and `src/nepi_rui/.../config-overrides.js` implements them with no new dependencies. Measured on the Jetson: `GENERATE_SOURCEMAP=false` (which also drops ~7MB from the deploy) plus babel-loader `cacheDirectory` take 63s to 32s, the babel cache alone being worth 18s (50s cold vs 32s warm); `RUI_SKIP_LINT=1` is worth 8s; `RUI_NO_COMPRESS=1` is worth 8s and costs ~13KB gzipped (292 to 305KB). All three on reached 15s.

Source maps were then turned back ON by default (2026-09-17) and the ~11s given back, because without them a browser stack trace lands in minified `main.<hash>.js` and a runtime RUI error cannot be traced to a source file — an undebuggable UI is not worth 11s of build time. The other two levers stay on: they cost only bundle size and a warning pass, not diagnosability. Each default is `${VAR:-default}`, so `GENERATE_SOURCEMAP=false ruibld` buys the 11s back for a throwaway build, `RUI_SKIP_LINT=0 ruibld` restores the lint pass (37 warnings), and `RUI_NO_COMPRESS=0 ruibld` restores full minification. Note `config-overrides.js` derives uglify's own `sourceMap` from the same env var, so the two never disagree. Lint is off by default deliberately: eslint-loader only ever warns here (nothing sets CI=true) so skipping it changes no output, but it is the only eslint signal in the repo — `npm run lint` is prettier, i.e. formatting, not linting.

Three findings worth not rediscovering. The script preamble (rsync, `chmod -R`, app scan, sed codegen) is only 3s of the total, so it is not a target; `build_nepi_rui.sh` now prints `RUI timing: setup+rsync Xs | npm build Ys | total Zs` to keep that visible. Parallel minification buys nothing here because the RUI compiles to a single bundle (`main.<hash>.js`) — `uglifyjs-webpack-plugin` with `parallel`/`cache` was implemented, measured at zero gain across two passes, and removed; earlier apparent gains came from rebuilding byte-identical bundles, which never happens once a source file changes. Do not re-add that dependency: webpack 3.8.1 already depends on `uglifyjs-webpack-plugin` ^0.4.6, which hoists to the top level on any node_modules installed without it, and 0.4.6 has no `uglifyOptions`/`parallel`/`cache` keys at all — it silently ignores the whole options object and minifies with defaults, dropping the `ascii_only` and `comparisons:false` workarounds react-scripts depends on, from a build that reports success. `bench_rui_build.sh` at the repo root re-runs the whole matrix on device in one pass and restores the default build when it finishes.

2026-08 — One sanctioned exception to decided-once capabilities — Device interface classes derive has_* flags from which constructor callbacks are non-None, once, cached, because that is what makes capability-flag-driven RUI rendering work. SimDeviceIF.apply_capability_profile() re-runs that derivation in place when an operator selects a robot config, because a robot's kind is exactly what those flags describe; the alternatives were rejected (rebuilding the instance re-advertises the same services and subscribers and starts a second status timer — note NodeClassIF DOES expose unregister_pub(s)/unregister_service(s)/unregister_sub(s)/unregister_class at node_if.py:1363-1440, so the objection is duplicate advertisement, not a missing teardown path; a node restart pushes an apps_mgr disable/enable cycle onto the operator for what looks like a dropdown). It is wire-safe ONLY because three properties hold: the full command surface registers once at construction regardless of any flag, every command callback independently guards on its own injected function being None, and ROS names derive from namespace not capability — so only the reported flags move. Profiles are applied whole, never merged, and a caps_lock keeps capabilities_query from reading a half-rewritten report. Registering any publisher or service conditionally on a capability flag breaks this. Do not generalize the pattern to other interface classes without the same three properties.

2026-11 — A control that must never turn itself on carries `'param': False` — `nepi_controls.get_params_dict()` skips any control whose init dict sets `'param': False`, so `ControlsIF` never saves it and no later path can re-apply it: not `init()` applying saved params at construction, not a config restore, not `reset()`/`factory_reset()`, not the `reset_controls` topic. The control comes up at its default on every start and changes only through an explicit `update_control`. Use it for any enable that commands hardware. First use: the Enable toggle of the MATE auto_move app's Stabilization control set (`../mate_robotics/Apps/nepi_app_auto_move`), whose methods will drive thrusters; the earlier precedent is the read-only pan/tilt connected indicators in `ptx_servos_node.py`. Two ControlsIF facts shaped the design and keep tripping consumers: `controls_updated_callback` is called with two arguments, `(control_name, update_value)`, and only from `set_control_value()`. A consumer that must follow a control therefore reads the live value with `get_control_value()` on its own loop instead of caching what the callback delivered. The auto_move stabilization loop does exactly that every 0.1 s, runs the selected method only on its timer thread, and publishes Enable, Method, state and message as one locked snapshot. Its methods live in a registry in a pure SDK module (`sdk/nepi_auto_move_stab.py`), so a new method is one function plus one registry entry, and the Method selector's options follow automatically.

2026-11 — NavPose timing comes from the per-group topics, never from the combined message — Three facts, verified in 3.4, decide where a consumer reads navpose time. (1) The combined `NavPose.timestamp` is the publish time. `NavPoseIF.publish_navpose` takes a `timestamp` argument but never passes it to `nepi_nav.convert_navpose_dict2msg`, which stamps `get_time()` (`system_if.py:730`, `nepi_nav.py:1253`), and `NPXDeviceIF` passes none anyway. A driver that republishes its last navpose dict while its telemetry is stale (rbx_nepi_connect does, once the telemetry is older than `NAV_MAX_AGE_MS`) therefore sends frozen values with fresh stamps, and neither the stamp nor the arrival time can tell. (2) When this was written every `time_*` field of `NavPose.msg` was float32, so a `time.time()` value in one moved in 128 s steps on the wire. They are float64 now (checked 2026-12-03), so that quantization is gone. Whether the combined message's `time_<group>` still holds the driver's read time after every republisher (navpose_mgr frames, an RBX republishing its last dict) has not been re-checked, so (3) remains the safe source. (3) The per-group topics (`<navpose>/orientation`, `/depth`, `/location`, `/heading`, `/position`, `/altitude`) carry the dict's `time_<group>` in a float64 `timestamp` (`system_if.py:649-712`): the driver's own read time, which stays old when the values freeze. The one slip is `pan_tilt`, stamped with `time_depth` (`system_if.py:718`). An NPX device publishes a topic for each group it has (`device_if_npx.py:637-646`), but a device's node-level NavPoseIF (`device_if.py:332`) publishes none, so whatever reads an RBX's republished navpose cannot get the read time. A consumer that needs acquisition time or frozen-data detection subscribes to the NPX's group topic. First use: the MATE auto_move optical flow stabilization plan (`../mate_robotics/Victoria_Overview/OPTICAL_FLOW_STAB_PLAN.md`, section 3.2), which reads `<node>/<dev>/npx/navpose/orientation`; that route also sidesteps the open own-navpose selection issue from engine commit `2be5ec8`. Of the two engine fixes listed in that plan's section 11, the float64 change has landed; passing the read time into the combined message had not, as of 2026-12-03.

2026-12 — Auto PT (`../nepi_apps_dev/nepi_app_auto_pt`) moves the pan/tilt from one place and never turns a mode on by itself — The 4.0 port (nepi_apps_dev d9a5c58 plus follow-ups, tested offline, not yet on hardware) settles these points. All pan/tilt motion comes from the end of `auto_1_process` (`sdk/nepi_process_auto_pt.py`). Each cycle one source owns the goal, in the order Track (a fresh locked track), Scan, Stabilize hold, manual. The goal is sent as an absolute goto clamped to the soft limits, with a 0.5 deg deadband, and position samples more than 10 deg outside the soft limits are ignored. Since the TARGETS merge (engine e65c5aa0, interfaces 04275e9, 2026-12-22; the Auto PT port is tested offline, not yet on hardware), Track aims from the Target's `source_yaw_deg`/`source_pitch_deg`. Those are the box center's angles from the image center, taken from the image FOV and corrected for image rotation (`nepi_targets.create_target_dict`). The merge removed `azimuth_deg`/`elevation_deg`, whose frame depended on whether the image navpose had a pan/tilt, and `x_center_deg`/`y_center_deg`, which the source angles replace with the same formula. The goal is the pan/tilt at image time, from the app's own position history, plus those angles, with the pan unwrapped near the current pan (`get_track_goal`). No mount pitch is subtracted, because the source angles never include one. The Target's system and global angles are not used. Their math in `create_target_dict` is commented out until the frame math is reworked, and they read 0, not −999, so nothing marks them as unset. Angle senses are those of the navpose fold and the detector: pan positive counter-clockwise seen from above, tilt positive down. A device that moves the other way is fixed with its PTX reverse settings, never in the app. Stabilize holds a look direction in the level frame from navpose roll, pitch and yaw. Since 2026-12-15 the heading is held only with the auto process's Hold Heading setting, which is off by default. Without it the hold is level against roll and pitch and turns with the platform, so a level platform returns to the captured pan/tilt. A world-fixed heading is only as good as the navpose heading: on the bench, the MicroStrain's magnetometer heading moved 48 deg beside the SS109's steel base with the board untouched, and the world-fixed hold panned to follow it. It applies only `pt_transform`, because `transform` is already folded into roll/pitch/yaw (`nepi_nav.py:1265-1271`), and it holds still when orientation is older than 1.5 s (0.5 s paused it between samples on a CPU-saturated 4-core box, where base_frame arrived at about 6 Hz and up to 0.9 s old). Its freshness check reads the combined navpose's `time_orientation`, which the 2026-11 navpose timing entry warns may not be a read time, so bench-check it against a frozen source. Scan with Stabilize on sweeps in a heading-level frame, level against roll and pitch and turning with the platform heading; the user chose this over a world-fixed sweep. The scan is fed its position in that frame (`get_scan_pantilt_dict`), the held axis is re-solved every cycle so the whole path stays level, scan goals are solved near their own pan (solving near the current pan turned a +170 return into −190 and pinned the sweep at −170), and the sweep also reverses at a device soft stop. The scanning, tracking and stabilize enables are not params and always start off, which applies the 2026-11 `'param': False` rule to node params. The process modules live in the app's `sdk/` under app-unique names (`nepi_process_auto_pt`, `_track`, `_scan`), because an app sdk file overwrites the engine file of the same name and `ProcessTrackIF` still imports the deleted `nepi_sdk.nepi_process_track`. Stabilize never commands from a raw attitude sample. On device1 the navpose yaw was magnetometer noise: 1 deg median and 5 deg p90 between samples, worse while the pan moved, against a gyro rate under 0.5 deg/s. Fed raw, it produced 1.3 to 1.6 GoTos/s with about 60% direction reversals (the "jumpy tracking"). The auto process now measures each axis's noise and smooths each axis only as much as that noise needs (median, at most 1 s). Hold and stabilized-scan goals move only past 3 sigma of the remaining noise, mapped through the pan/tilt geometry. A track goal's image-to-now attitude correction is cut by the same noise. A yaw step no 60 deg/s turn could make is a heading reference change, so Stabilize re-captures instead of swinging. Roll and pitch never re-capture, because gravity is their reference, so a fast tilt is real motion. Testing all three re-aimed the hold at 69 deg down after a hand tilt on 2026-12-07, triggered by `sec_from_msg_stamp` misreading about 10% of stamps (see the 2026-12 `sec_from_msg_stamp` entry in src/nepi_engine/CLAUDE.md). Source `*_deg_per_sec` rates are not used, because nepi_nav fills them only from NavPoseOrientation sources. Slow multi-second heading excursions still move the hold; only gyro fusion at the attitude source fixes that. Every auto goal is rounded to the pan/tilt's `move_decimal_place` before the deadband and the retry, because the PTX interface floors each goal to that many places. On .103 the IQR was at 0, so a 0.575 deg tilt goal stopped at 0.00 and was re-sent every second for 3 minutes (173 times), and sub-degree corrections were lost. Its driver works in 0.01 deg, so it is now at 2, saved in its user config. A Stabilize hold that reaches a pan/tilt stop parks there until the platform turns back or the hold is re-captured (toggle Stabilize, or any manual move). A 77 deg board yaw pinned the IQR at -60 deg that way on 2026-12-07, which looked like Stabilize doing nothing. A track goal is sent only when the unrounded goal is more than the Track Retarget Distance (`retarget_deg`, default 1.0 deg) from the last goal sent and the rounded goal has changed. With Move Decimal Place 0, a target sitting between two whole degrees otherwise flipped the rounded goal back and forth: about 80 GoTos a minute against a still target in a closed-loop simulation, which was the constant small adjustments seen at FOV 150 on 2026-12-14. Since 2026-12-17 a manual position move (slider, GoTo or Home) with Stabilize on and a fresh attitude moves the held direction instead of dropping it (stab state `move`). A pan move keeps the held elevation, and a tilt move sets a new one: the elevation that tilt looks at from the move's pan. The tilt is solved for that elevation along the way, and the move becomes the hold when it ends. Before this, a slider pan from 47 to −59 deg on a board at 13.5 deg roll left the true level tilt 21.6 deg off, because a manual move sent Stabilize to capture and it re-captured wherever the camera ended up. Without an attitude, a manual move still goes to capture. The IQR moves both axes on one straight line, so they arrive together. Sent a far goal whose held axis is solved for the pan it has now, it spreads that axis's correction over the whole sweep: a stabilized scan's camera was 10 deg off level mid-sweep and right only at the ends. So a stabilized scan and a stabilized manual move are both sent as waypoints at most `SWEEP_LEAD_DEG` (10 deg) ahead, each with the held axis solved for that waypoint, and the next waypoint goes out once the position is within half the lead (`updateSweepWaypoint`). In a closed-loop IQR simulation at the recorded attitude, the level tilt stayed within 0.1 deg over both, against 9 to 22 deg off before, at 2.5 GoTos/s with no loss of sweep speed. Whether the real IQR slows down at each waypoint has not been bench-checked. The elevation is measured against gravity through the pt_transform mount, the same frame as the hold. A stabilized scan stays level in the heading-level frame instead, which passes the mount through on both sides, so the two differ when the mount has roll or pitch. Track's Lock Min Look default is 0.6. At 0.85 it rejected 57% of frames of the one person being tracked on 2026-12-17 (same-person look score: median 0.82, p10 0.62, min 0.32), so the track paused about 0.8 s at a time and re-locked onto other objects. A replay with person-only classes went from 41 gaps and 12 locks at 0.85 to 13 gaps and 1 lock at 0.6. The track results carry a `track` sub-dict holding exactly the Target fields, because the strict converter refuses extra keys. That sub-dict feeds both the Track message and the status's `track_target`. When the track process returns no result, the node sets `track_target` to a blank Target, and its timestamp of 0 makes the image publisher remove the Track Goal mark (2026-12-23, offline only). Before that, the mark stayed on the image after the track timed out, because the image publisher's `statusCb` re-fed the stale track every second and its 1 s watchdog never fired.


## PUSH EDITS WORKFLOW

When told "push edits", execute the full push workflow documented in nepi_claude/NEPI-FORGE.md under PUSH EDITS WORKFLOW. That document is the authoritative source for the procedure. The short version:

1. Audit all submodules for pending changes (git submodule status + git status inside each modified submodule)
2. Commit inside each submodule with a specific commit message (checkout main first if in detached HEAD)
3. Push each submodule to its own remote (origin main)
4. Update and commit superproject submodule pointers
5. Push nepi_engine_ws main to origin
6. Verify: no + prefixes in git submodule status


## SESSION SUMMARY INSTRUCTIONS

Before committing at the end of any Claude Code session, write a summary to .claude/sessions/YYYY-MM-DD-brief-topic.md covering:

- Decisions made during this session
- Architectural discoveries or new constraints found
- Test results (what passed, what failed, what was unexpected)
- Unresolved issues or items for the next session

Session files are gitignored. They are supplementary context, not the authoritative source. The authoritative sources are this CLAUDE.md, nepi_claude/NEPI-CODEX.md, and nepi_claude/NEPI-LORE.md.

The session-start hook at .claude/hooks.json loads the most recent session summary automatically. Session files older than 7 days are ignored on load. Files older than 14 days are auto-pruned.


## SUBMODULE DEVELOPER REFERENCES

Read these files only when working in the relevant submodule:

- src/nepi_engine/CLAUDE.md — core engine, managers, SDK, API
- src/nepi_apps/CLAUDE.md — application packages
- src/nepi_rui/CLAUDE.md — web UI (Flask + React)
- src/nepi_interfaces/CLAUDE.md — ROS message/service definitions
- src/nepi_drivers/CLAUDE.md — hardware driver packages
- src/nepi_ai_frameworks/CLAUDE.md — AI model framework adapters
- nepi_setup/CLAUDE.md — deployment and setup scripts


## PROMPT GENERATION MODE

When a user message begins with "prompt:", enter prompt generation mode. Full instructions are in src/nepi_claude/NEPI-PROMPT.md — read that file before generating any prompt.

If the user types "prompt:" with nothing after it, respond: Please describe the task after "prompt:" and include the target submodule if known.


## REFERENCES

- src/nepi_claude/NEPI-CODEX.md — Platform identity, features, and design decisions
- src/nepi_claude/NEPI-LORE.md — Portfolio-wide philosophy, voice, and development standards
- src/nepi_claude/NEPI-FORGE.md — Lifecycle stages and release checklists
- src/nepi_claude/NEPI-PROMPT.md — Prompt generation mode instructions
