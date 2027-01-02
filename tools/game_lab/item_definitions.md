# Item definitions in Game Lab

## Try Frostbite

Open **Game Data → Items → Item definitions → Weapons → Frostbite**. This library starts with one weapon type, **Great Axe**, and one weapon. Use **… → Duplicate** to make a second weapon. Name it **Rime**. Both follow Great Axe. Editing Rime never changes Frostbite.

| Where you edit | What follows the change |
| --- | --- |
| Great Axe under Base types | Every Great Axe weapon that still inherits that setting |
| Frostbite under Item definitions | Frostbite alone |
| Great Axes under Weapon proficiencies | The identity of the training shared by the assigned types |
| Erik under Characters | Erik’s score. It starts at 90 for Great Axes |
| Standard weapons under Proficiency | Reward levels for definitions using that profile |
| Great axe under Movesets | Skill assignments and animation overrides for followers |

**Damage.** Open **… → Calculation**, pin Frostbite and choose **Open weapon type · Great Axe**. Set base damage in the type editor. Save the draft. With the starter data, changing 117 to 130 gives Frostbite 130 slashing damage. Set 100 on Frostbite and change Great Axe to 150. The [pinned breakdown](../../docs/screenshots/game-lab-items-pinned.png) explains why you still see 100 and what restoring inheritance would give you. Re-entering the inherited amount restores inheritance as well. This example uses a private draft. It includes no character bonuses.

**Skills.** In [Frostbite’s Skills section](../../docs/screenshots/game-lab-items-skills.png), expand Thrust. Shaft bash comes from the Great axe moveset. Change one assignment or reset it. Turning **Enabled** off keeps the assignment. An optional availability condition belongs to the slot. The editor records it for future gameplay checks. A skill can occupy one active slot. Choose Move, swap when both skills fit, or cancel.

**Reuse.** Configure skills directly or select a source. Turning inheritance off takes the current assignments with you, including disabled slots. Selecting a source again offers to keep differences or take the source assignments. Check individual overrides after switching. **Save as reusable moveset** creates an independent draft from the assignments. Select it in **Unfinished** and save it. Creating it leaves the original source unchanged. The skills and animations keep their own shared identities.

**Animations.** The skill supplies the default animation. A slot can override it and supply additional compatible animations. Preview uses the first animation. Random and conditional animation selection, combat progression and proficiency rewards beyond the existing profile editor remain separate work.

## Ownership and migration safeguards

1. Give each weapon exactly one direct weapon type. Use tags, groups or selections for categories such as two-handed weapons.
2. Keep types independent. Do not link one weapon to another for inheritance.
3. Duplicate with fresh identity and creation time. Copy owned data independently, retain shared links and leave inherited values unset. Leave reminders, reviews and publication behind.
4. Distinguish single values from collections. Restore individual values. Disable and re-enable inherited collection entries without changing their source.
5. Assign one proficiency to each type. Character scores follow that identity. Zero training permits use. Changing a weapon’s type does not transfer or erase scores.
6. Keep reward profiles, skill pools and local reward adjustments separate from proficiency identity. Sharing a moveset does not share experience.
7. Store slot availability and its condition on equipment. Keep grants and character loadouts separate from default assignments.
8. Keep reusable movesets independent. Export only the skill and optional animation pool per assigned slot. Keep timing and balance adjustments in Actions.
9. Check skill eligibility, individual exceptions, slot fit, animation compatibility and duplicate active assignments before accepting a source. Report conflicts without silently dropping choices.
10. Use the same resolved definitions for the workspace, saving, review and preview. A pinned comparison never changes the active owner or publishes anything.

## Seven implementation stages

1. Inventory the previous project, its references and pending edits. Make and verify a recovery copy.
2. Flatten the reviewed starter definitions. Preserve Great Axe and Frostbite UUIDs. Transfer the grip, combat method, tags, shared links and 117 damage to Great Axe.
3. Reconnect Erik, Gruk and the Practice warrior to Frostbite. Retain Frost nova. Remove the extra freeze on parry while keeping parry stagger and the shared freeze effect.
4. Move Erik’s 90 points to the Great Axes proficiency. Retain the Standard weapons reward profile and skill pool.
5. Separate assignment sources, slot settings, animation choices and action adjustments. Support local configuration, reuse and selective reset.
6. Connect the type wizard, weapon editor, character scores, reference review and pinned calculation in the shared workspace.
7. Verify the clean starter, isolated older examples, duplication, persistence, the actual Library and Playtest cleanup. Record deferred editor work separately.

### Three release checks

- **Recovery.** Keep the original data and published resources intact. The six revised starter records use definition format 12. Untouched records retain their versions. The loader separates earlier per-action patches in memory. An unrelated old project with nested types or missing training needs explicit mapping before use. Never guess which designer definitions to delete.
- **Isolation.** The [extra axes](../../tests/game_lab_fixtures.gd) exist only in private test libraries. Protect local drafts, review files and saved UUIDs. Never use an example fixture to repopulate the real project.
- **Verification.** Run [item checks](../../tests/game_lab_items.gd), [storage checks](../../tests/game_lab_storage.gd) with `-- --verify-baseline` on a clean checkout, and [workspace checks](../../tests/game_lab_workspace.gd). Test the saved source change and a pending local override separately. Reopen the data and confirm that publication has not changed.
