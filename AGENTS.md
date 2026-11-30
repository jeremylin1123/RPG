# Active character baseline

- Development is paused by the user's explicit instruction (2026-11-30).
  Read `docs/turn-based-plan.md` before resuming. Do not continue character art,
  battle features, or rendering without a new request to resume.

- The playable World now uses **turn-based encounters**, with enemies on the
  left and the traveler on the right. `scripts/turn_battle.gd` owns combat;
  `tests/verify_turn_battle.gd` covers it. Old isolated realtime actor tests are
  regression coverage, not the current gameplay. Archer production is paused.
- The user requested quieter idle movement. `scripts/quiet_idle.gd` holds the
  approved neutral sprite with subtle breathing; original atlas hashes stay intact.

- This branch's approved in-game character is **traveler_v2**, a 3D-rigged
  character rendered into eight-direction 2D sprite atlases. It is NOT the
  earlier runtime 2D paper-doll system.
- The authority is `data/character_version.json`, `scenes/Player.tscn`, and
  `assets/traveler/traveler_frames.tres`. The user-approved video is
  `C:/Users/User/rpg-stage/blender3d/v2/traveler-v2-map-walk.mp4`.
- Never silently substitute `rpg/paperdoll*` assets, rigs, previews, or releases
  for this character. Those branches are separate prototypes. Their hairstyles
  and scout/herbalist outfits are not implemented v2 character variants.
- Before describing active character features, inspect the active Player scene
  and actual runtime assets. Before producing a demo, identify the source branch
  and character version; use the active project unless the user requests another.
- Run `tests/verify.gd` and the exported release probe for character/release work.
  The checks verify the actual loaded atlases against the approved version.
  Never update baseline hashes merely to make a failing check pass; a character
  art/version change must be explicitly authorized by the user.
- Read `docs/character-pipeline.md` for v2 reuse and new-character production.
- Keep all edits in this worktree. Do not operate Blender, modify `D:/RPG`, merge
  branches, or replace the approved character without explicit new authorization.
