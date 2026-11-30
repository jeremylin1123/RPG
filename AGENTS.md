# Active character baseline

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
