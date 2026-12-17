# Magic Progression Implementation Plan

> **For agentic workers:** Execute and test each feature before considering it complete.

**Goal:** Six distinct Godot 4 spells, unlocks from campaign victories, individual mana costs/cooldowns, two potion types, readable hotbar, and balanced waves.

**Architecture:** `spell_book.gd` defines stable spell data and stage unlocks. Player controls casting, cooldowns, and signaling to HUD. Specialized effect nodes resolve enemy damage while retaining the existing fireball. The established `GameProgress` saved highest cleared stage determines unlocked spells, so new saves and continue are consistent. Chests select health/mana loot deterministically per stage.

**Tech Stack:** Godot 4/GDScript, existing tile/particle sprite sheets, existing sound archives.

## Steps

- [ ] Add regression test for spell unlock gates, mana/cooldowns, AoE, damage-over-time, potions and persistent save; confirm fail before implementation.
- [ ] Define spell catalog and integrate spell selection and casting with `player.gd`; keep fireball API compatible.
- [ ] Implement ice/arcane/fire/lightning/meteor effects in Godot 4 scripts with existing visual assets and distinct sounds.
- [ ] Update chests, stage rewards/save/loot types and HUD controls, including clear potion and cooldown indicators.
- [ ] Rebalance wave compositions around unlock progression while preserving fixed stats per species.
- [ ] Run new and existing headless Godot smoke tests and asset verification.
