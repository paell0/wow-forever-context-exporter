# Changelog

## v1.6.2 — 2026-12-19

- Fixed an issue where WoW Forever could return empty display text for a populated plan input. The built-in example and pasted FCPLAN/1 drafts now use the underlying text in that case.
- Fixed pasted drafts being lost when closing and reopening the plan editor. Clearing the input still disables acceptance.
- Added a regression test covering the example, an eight-task plan and an empty input. 178 simulated Lua 5.1 tests passed. This package has not been tested in-game.

## v1.6.1 — 2026-12-15

- The new blue and gold grimoire replaces the generic note on the minimap. The gold infinity symbol is centered for the small button.
- Added matching artwork to the addon metadata and documentation. No saved data changes.
- 177 simulated Lua 5.1 tests passed. In-game verification is pending.

## v1.6.0 — 2026-12-15

- Navigate directly between eight sections from a shared sidebar. The report starts collapsed and opens for review or copying.
- Set character preferences, session length and AI response language. Choose Quick, Standard or Full reports.
- Browse 48 carried items per page with icons, quality borders, tooltips, search and category filters. Mark items to keep or choose candidates A and B.
- Compare available item stats in game. Missing values are marked with a question mark.
- Preview a plan before accepting it. Track active tasks with a progress bar and a collapsible editor.
- Search item origins, manage protected items and browse saved talent builds separately from import codes.
- Includes ten UI languages. 177 simulated Lua 5.1 tests passed. Live validation is still pending for this build.

For WoW Forever 1.60.1 (interface 16001). Replace the ForeverContext folder with the game closed. Keep your saved variables.

## v1.4.1 — 2026-11-11

- Put comparison candidates A and B immediately after the report header, ahead of character/equipment context, and state the focused export scope explicitly.
- Skip full bag scans during comparison and restrict origin notes/freshness checks to candidate IDs. Overview still uses the saved bag preference; no export settings are reset.
- Keep current talents, professions, equipped gear, stats, buffs and any existing plans, keep preferences or selected talent profile. Omit empty advice sections, the duplicate comparison question and the unrelated plan-format example from comparison exports.
- Encode literal pipes only at plain-text display boundaries and read displayed input back into raw protocol strings. Fixes copied examples such as LEVEL|26|Reach losing their separator/R in the client. The protection covers reports, plan examples/reopened drafts, profiles and other multiline tool buffers without double encoding.
- Treat INVTYPE_NON_EQUIP_IGNORE as non-equippable in bag-detail expansion and the equipment filter. Consumables/quest objects remain listed in inventory exports without being expanded as combat gear.
- Added 11 focused behavior checks. Nine fail against v1.4.0, including the buried candidates, bag/source noise and pipe-copy regressions; two retain unchanged behavior checks.

Validation: 155 simulated Lua 5.1 tests passed. Clipboard checks model the pipe/reset behavior seen in a live v1.4.0 export; the new client clipboard round trip remains pending verification in game.

## v1.4.0 — 2026-11-11

- Replaced the nine-button footer with two numbered copy steps, More tools and Settings. Always-visible instructions explain Ctrl+C and Ctrl+V; clipboard copying and AI interaction remain manual.
- Added an optional-tools menu with a plain-language purpose for each feature. Existing direct commands remain available, with `/fcontext tools` added for the menu.
- Simplified Settings to language, opt-in carried bags and spoiler preferences. Individual report categories and source observations are behind Choose report details. Opening either view preserves existing saved choices; bag switches stay synchronized.
- Guided item comparison with numbered slots, live next-step instructions and a prepare action enabled only when both references are valid. Pasted links work without pressing Enter, and exact variants are preserved.
- Guided AI-plan import with Paste, Check and Use steps, a compact empty view, visible paste area, optional example and task controls shown only when relevant. Plans are never accepted automatically.
- Added bounded extraction of one FCPLAN/1 block from a full Markdown-fenced AI reply. Plain plan blocks still work; multiple plans, incomplete fences, invalid fields and oversized input are rejected by the existing strict parser. Player text is never executed.
- Added simpler guidance inside bag, keep, source and saved-talent tools. Bundled 301 UI strings in all 10 languages; report labels/protocols remain English and player/game text is preserved.
- Added a beginner guide and updated all 13 README languages. Added 12 behavior checks covering the new navigation, settings, comparison and AI-reply workflows.

Validation: 144 simulated Lua 5.1 tests passed. Approximate layouts were reviewed from addon anchors in Spanish and German; actual client rendering, wrapping, fonts and interactions still require in-game verification.

## v1.3.0 — 2026-11-11

- Added automatic interface-language detection and an immediate manual selector in Export options → Language, also available through `/fcontext language`, `/fcontext language <locale>` and `/fcontext language auto`.
- Bundled 232 UI strings in English, Spanish, Brazilian Portuguese, French, German, Italian, Russian, Simplified Chinese, Traditional Chinese and Korean. Unsupported locales fall back to English; enGB/esMX share English/Spanish catalogs.
- Saved language preferences account-wide without resetting per-character plans, profiles, notes, goals or export options. Switching updates existing controls without a reload or a new report snapshot.
- Kept report labels, AI instructions and import/export protocols in English. Game names/descriptions and player-authored text remain untouched.
- Translated tool labels, statuses, validation messages, progress checks and minimap help. Added client-font selection for addon-owned CJK/Cyrillic text, retained exclusive-window/combat handling, and reserved more space in export options for translated labels.
- Added offline catalog compilation with key/token validation, integrated it into packaging and documented translation editing and quality limits. Updated all 13 README languages. Catalogs include machine-assisted drafts and curated common controls; native-speaker review is welcome.
- Added 18 localization checks, including switching languages across all tools, account-wide overrides, English report preservation, item/draft integrity, native font contracts and cleared-candidate/keep-row/status refresh regressions.

Validation: 132 simulated Lua 5.1 tests passed. Actual client rendering, wrapping and translated layouts still need in-game verification.

## v1.2.0 — 2026-11-11

- Added a per-character item-source notebook: referenced dungeon/quest/vendor/profession origins, explicit player confirmation, direct merchant/displayed-quest-reward observations, and unconfirmed/outdated status. Unknown origins stay unknown; no complete loot database is claimed.
- Added activity talent profiles with capture of committed nodes, native game export codes when available, bounded FCLOADOUT/1 preview/import/export, selection and rank/entry comparison. Profiles never apply talents. Wrong classes, old builds and impossible client targets are flagged.
- Added client-build/date freshness information and explicit plan-review acknowledgement without changing the original snapshot reference. No automatic internet rule-update service is implied.
- Added opt-in carried-bag reports and a browser with item quantities, exact variants, reagent/equipment metadata, known vendor prices and A/B selection. Bank/mail/other characters are excluded; unknown data is not zero or empty.
- Added per-character keep reasons covering all variants/copies of an item ID, editable protected lists and an unprotected-alternatives filter. Exports ask before disposal; no inventory action is automated.
- Added spoiler-free exports that suppress quest/source discovery details and ask the AI to avoid future rewards, plot, boss names and routes.
- Added 16 report-category switches, source-observation controls, commands and toolbar buttons. Profession data and plan deltas respect category choices. Existing defaults migrate with bags off.
- Unified all tool windows under the existing exclusive-window navigation, cache/focus guards and combat closure. Reference snapshots remain stable when returning without refreshing.
- Added 36 community-tool checks, expanded documentation in all 13 README languages, and included the implementation plan and full workflow guide.

Validation: 114 simulated Lua 5.1 tests passed. Live verification of the new tools and layouts remains pending.

## v1.1.2 — 2026-11-10

- Use the same equipment-slot reader for reports and progress snapshots. A pending item ID no longer records an occupied slot as empty or invents an equipment removal; a readable item link can resolve its ID. Failed texture reads cannot confirm an empty slot.
- Treat restricted or malformed staged-talent data as unverifiable in both exports and progress checks, instead of assuming there are no unapplied changes.
- Mark an existing report outdated after accepting/archiving a plan or changing a manual task. Returning preserves the reference snapshot and asks for Generate / refresh; Select all stays disabled until refreshed.
- Stop scanning equipment, professions and talents on every draft keystroke. Editing a preview invalidates it once while retaining the accepted plan.
- Added eight regression checks, including background-report consistency and all three staged-talent lists. All eight detect the previous v1.1.1 behavior.

Validation: 78 simulated Lua 5.1 tests passed. Live verification remains pending.

## v1.1.1 — 2026-11-10

- Fixed Progress plan and Compare items appearing underneath the report's scroll text. Editors now use a higher frame strata and an opaque background.
- Show only one addon window at a time. Editors temporarily hide the report, close each other when switching, and restore the same report/options when dismissed.
- Pause report cache retries while editing so background loading cannot steal keyboard focus. Interrupted reports can be refreshed after returning; closing an editor does not advance the snapshot reference.
- Keep focused-report navigation and combat closure from reopening an unwanted window.
- Added six window-navigation checks and improved the simulated client to account for inherited visibility, frame strata and native close-button behavior. Five targeted regressions also fail against v1.1.0.

Validation: 70 simulated Lua 5.1 tests passed. Live confirmation of the window fix is pending.

## v1.1.0 — 2026-11-10

- Added a per-character progress planner with preview-before-acceptance, automatic checks for level, skill, equipment, committed talent ranks and gold balance, plus player-controlled manual tasks.
- Added comparison of two dragged/pasted item candidates. Full item references are preserved, uncached data is retried, and hypothetical loadout effects are distinguished from current-character effects.
- Added focused Overview, Talent points, Gear advice, Next session and Review plan reports with purpose-specific AI requests.
- Added accepted-plan reviews, reference snapshots, observed changes, and the two most recent archived plans. New reports do not overwrite the active plan's reference.
- Added a bounded FCPLAN/1 data format requested in exported prompts. Imports are never executed and invalid drafts cannot replace an accepted plan.
- Moved goals/options, plans, candidates and snapshots into per-character saved variables, with migration of existing goal/options defaults. Minimap settings remain account-level.
- Added planner/comparison windows, task pagination, relevant game-event refreshes, combat guards, documentation and commands. Previous precision fixes and the minimap button are retained.

Validation: 64 simulated Lua 5.1 tests passed. Live verification of this larger feature update is pending.

## v1.0.5 — 2026-11-10

- Fixed phantom off-hand damage and attack speed when no off-hand weapon is equipped. Shields are not treated as weapons; missing metadata is marked unavailable.
- Read talent descriptions with the current-rank trait tooltip, including client-reported bonus ranks. Generic descriptions are explicitly marked unverified instead of being presented as current-rank effects.
- Marked set bonuses as active, inactive, or unknown, using equipped-piece counts, localized client set text, and client disabled-line information. Inactive thresholds such as 3/5, 4/5, and 5/5 are no longer left unlabelled when only two pieces are equipped.
- Collapsed equal resistance-stat aliases and retained conflicting values with a warning.
- Cleaned two-form plural markup, removed armor duplicated as a resistance, clarified the raw client-stat label, and added guidance against adding repeated shared talent-currency balances.
- Added 14 precision regression tests and updated documentation in all 13 languages. The minimap button is retained.

Validation: 37 simulated Lua 5.1 tests passed. The corrections use cases identified in a live v1.0.3 export; verification of this new version in game is still pending.

## v1.0.4 — 2026-11-10

- Added a minimap button to open or close the character export window with a left-click.
- Added dragging around the minimap with a saved position, including support for square minimaps.
- Added `/fcontext minimap` to hide or show the button; visibility is saved between sessions.
- Added an English tooltip explaining the controls. No additional addon libraries are required.
- Updated all 13 READMEs and added six minimap interaction and persistence tests.

Validation: 23 simulated Lua 5.1 tests passed. In-game verification of this version is still pending.

## v1.0.3 — 2026-11-10

- Fixed an invalid scroll-frame type and template name that stopped the export window from loading completely.
- Restored the correct WoW scroll methods used when displaying, scrolling, and selecting the report.
- Corrected the simulated UI client so invalid frame types and template names cause test failures.
- Added regression checks for the report area, footer buttons, and selecting long reports.

Validation: 17 simulated Lua 5.1 tests passed. The corrected version still requires in-game verification.

To update, close WoW, replace the existing `ForeverContext` addon folder with the folder from the new ZIP, restart the game, and run `/fcontext`.
