# Shared Game Data workspace

RPG-244 covers the first four stages. Open **Game Data → Items → Item definitions → Weapons → Frostbite**. The Library and entry list stay available at the left. The editor owns the fields. The top bar identifies the current definition, what your change affects and whether it is saved. The bottom actions apply to the definition you are looking at.

## Try it with Frostbite

1. Open Damage, change the base value and choose **Changes**. Compare the old and new values. Reset one field to its last saved value or leave it changed. Resetting to an inherited value inside a weapon editor remains a separate operation.
2. Open **Information → Inheritance** to inspect [where the values come from](../../docs/screenshots/game-lab-workspace-inheritance.png). **Uses** opens dependencies. **Used by** finds definitions that refer to this one. **Notes** shows the design note.
3. Choose **••• → Calculation** and [pin Frostbite's damage](../../docs/screenshots/game-lab-workspace-damage.png). Follow a link to a material. A pinned Weapons list stays on Weapons until you ask to show Materials. Pinning a list and pinning information work independently.
4. For a weapon that uses the material, edit its damage factor. Tick the material in Calculation to try its changes temporarily. An explicit weapon value may override the material calculation. The saved comparison stays fixed until a save or reload. The preview never saves a material.
5. Go back, open Requirements and [start a local check](../../docs/screenshots/game-lab-workspace-condition.png). Browse Stats. Go back to resume the same unfinished check. **Apply to Frostbite** puts the condition on the weapon draft. Save the weapon separately. The [condition opened from Core](../../docs/screenshots/game-lab-workspace-shared-condition.png) is a shared definition with its own save actions.
6. Use **Unfinished** for a [review of open changes](../../docs/screenshots/game-lab-workspace-review.png). Resume an entry, discard it after confirmation or tick the definitions to save. Closing with work left offers review, explicit loss of changes or a return to editing. An unfinished local form must be applied or cancelled before its owner can be saved.

## Where changes go

| Action | What changes |
| --- | --- |
| Apply to an owner | The local component becomes part of that owner's in-memory draft. |
| Save draft | Writes that definition and its internal property bindings to the working project. Include a new shared dependency explicitly or save it first. Structural validation still applies. |
| Save as complete | Checks required data and dependencies and asks you to confirm the current values, including defaults. Uses the existing value review. If confirmation fails after writing a draft, Game Lab tells you it saved a draft. |
| Project → Review publication | Review and explicitly publish saved definitions through the existing publication process. Neither save action publishes. |
| Project → Review external changes | Inspect project changes. Keep your version, choose the project version after a discard warning, or postpone a conflict. Unrelated compatible edits survive reload. A removed or moved owner may require resolving the conflict before reload. |
| View | Filter the list by saved state, switch suggestions, editor menu and field guide. A hidden entry stays open. Use **••• → Clear filters** to see it again. |
| ••• | Review saved values, use Preview or Tuning and manage the selected definition. Finish active work before destructive changes. |
| Focus | Collapse the navigation panels temporarily. Restore returns to the previous layout. |

Use **Alt + Left / Right** to travel, **Ctrl + F** to search the list, **Ctrl + N** to start a new entry, **F1** for category guidance and **Esc** to close supporting information. **Ctrl + S** applies an open component or saves the active definition. **Ctrl + Shift + S** reviews unfinished work. **Ctrl + Z / Y** use compatible existing history. Text fields keep their own editing behaviour.

## Implementation and safeguards

[Workspace](workspace.gd) coordinates the [layout](workspace_layout.gd), [sessions](workspace_sessions.gd), [supporting information](workspace_support.gd), [save and reload checks](workspace_store.gd) and [review dialogs](workspace_review.gd). The [Library](library_navigation.gd) still owns category and filter navigation. The [walkthrough test](../../tests/game_lab_workspace.gd) drives the running scene with a private library.

### Stage 1. Shared controls and navigation

1. Use one workspace inside Game Data. Keep the Library accessible while editing.
2. Let each editor own its fields, validation and specialised interactions. Share the surrounding commands.
3. Keep the owner, local or shared scope, unsaved state, completion and publication visible and distinct.
4. Route direct links, entry selection and return paths through the session controller. Resolve remembered destinations by UUID and skip missing entries.
5. Keep filters and pinned lists separate from the active editor. Never switch definitions because search results changed.

### Stage 2. Editing sessions

6. Reuse an owner's unfinished form, including incomplete local input. Keep session state out of project resources.
7. Save a location separately from an edit. Return to the section and scroll position where available.
8. Keep local Apply separate from saving an owner. Block a save while a component is unfinished.
9. Preserve native field undo. Allow workspace history only where the existing snapshot can affect the current definition alone.
10. Show unfinished work across owners. Make discard explicit and let the designer cancel closing.

### Stage 3. Supporting information

11. Use one optional supporting panel. Allow following the current owner or pinning a specific definition.
12. Temporarily replace pinned information and restore it on close. Let narrow layouts switch between views.
13. Use existing dependency, inheritance, validation and reminder services. Direct changes to their owner.
14. Use the existing weapon damage calculation. Keep saved, current and opt-in temporary results separate.

### Stage 4. Saving and external changes

15. Build a save from the last saved project plus selected rows. Preserve other drafts and the identities of existing definitions.
16. Validate and confirm completion using the existing review service. Keep publication separate.
17. Compare project files before writing. Scan additions, renames, changes and deletions by identity before applying a reload.
18. Retain unresolved edits, block conflicting writes and rebase compatible history only after validation.

### Additional safeguards

- Check for different edits to the same shared definition across open forms. Do not silently include unrelated work in an owner save.
- Recheck the project when accepting a reload. Stop if files changed again during review. Require confirmation before replacing unfinished work with project data.
- Exercise the actual Library and saved files in an isolated project, including interruption, return, selective saving and a check that no publication file was written. Preserve older editor routes until their replacements pass the relevant workflows.

## Remaining work

Stages 5 and 6 remain separate. Existing specialist creation flows, older inspection tools and non-Game Data workspaces still have their own controls. Continue the [editor migration and retirement checklist](refinement_checklist.md#retiring-replaced-editors-and-workspaces) one editor at a time. The shared Calculation panel currently handles weapon damage. Other calculations remain in their editors. Only one supporting panel can be pinned. In-memory sessions end on exit. Automatic crash recovery, restoring a previous workspace and advanced undo history are future ideas.
