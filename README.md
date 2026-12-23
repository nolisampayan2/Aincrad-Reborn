# Aincrad Reborn (Roblox R6)

An R6 Roblox experience inspired by Aincrad, featuring custom boss NPCs and equipment.

- **Place ID:** `131097269900436`
- **Universe ID:** `10793403970`

## Contents

- `src/ServerScriptService/BuildRedCommander.luau` — Self-contained Luau builder script that constructs the **Red Commander** R6 boss NPC in `Workspace`, including:
  - Standard R6 character rig (`Humanoid.RigType = Enum.HumanoidRigType.R6`, `MaxHealth = 2000`, standard R6 `Motor6D` joints)
  - Crimson plate armor with white/silver trim, high collar, gorget, pauldrons, thigh tassets, knee guards, boots, and center tabard with white cross emblem
  - Seamless flowing white commander cape
  - Slicked-back ash grey-brown hair with side strand and centered commander face
  - **LiberatorShield** (mounted on `Left Arm` with silver beveled rim and crimson cross)
  - **LiberatorSword** (vertical double-edged broadsword held in `Right Arm` with flared silver crossguard, crimson cross emblem, and pointed wedge tip)
- `src/ServerScriptService/AttachSAOHealthBar.luau` — Attaches the 3D curved SAO stepped HP arc (`SAOCurvedHPBar`) wrapping around Red Commander's head/shoulder, the floating faceted crimson crystal (`SAOCrystal`) with dark outline and bob/spin animation, a clean nameplate, and the reactive `SAOHealthBarController` (Green `> 50%`, Yellow `30%–50%`, Red `< 30%`).
- `src/ServerScriptService/SwordCombatServer.luau` — Equips spawning players (R6 & R15) with an Iron Sword and diagonal back scabbard, handles back draw/sheath `Motor6D` handoffs, 4-hit M1 combo cooldowns, and server-side hit detection.
- `src/StarterPlayer/StarterPlayerScripts/SwordCombatClient.luau` — Input Action System bindings (`[E / 1]` Draw/Sheath, `[LMB]` M1 Combo), smooth procedural upper-body animations, slash trails, SAO hit flash + damage popups, and control hint HUD.
- `src/ServerScriptService/RedCommanderLifecycle.luau` — Handles Red Commander's non-ragdoll SAO death trigger, 6-second boss respawn loop, and SAO teleport entrance broadcasts.
- `src/StarterPlayer/StarterPlayerScripts/RedCommanderVFX.luau` — Client-side SAO polygon shatter death VFX (64+ glowing shards + `CONGRATULATIONS!` banner) and SAO cyan teleport pillar + converging polygon spawn VFX.

## Usage in Roblox Studio

Run `src/ServerScriptService/BuildRedCommander.luau` in the Roblox Studio Command Bar (or as a server setup script) to spawn or rebuild `Workspace["Red Commander"]` in front of your `SpawnLocation`.
