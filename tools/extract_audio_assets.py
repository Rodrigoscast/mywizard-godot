"""Extract only the audio needed by the prototype from the user-supplied ZIPs.

Original packs stay untouched in source_assets/music/. Running again is safe.
"""

from pathlib import Path
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "source_assets" / "music"

SELECTED = {
    "PGS Fantasy RPG Music Pack.zip": {
        "PGS Fantasy RPG Music Pack/Town-Village Theme 1.ogg": "assets/audio/music/menu.ogg",
        "PGS Fantasy RPG Music Pack/Dungeon-Exploration Music 1.ogg": "assets/audio/music/dungeon.ogg",
        "PGS Fantasy RPG Music Pack/Battle Music 1.ogg": "assets/audio/music/battle.ogg",
        "PGS Fantasy RPG Music Pack/Event Music 2.ogg": "assets/audio/music/victory.ogg",
        "PGS Fantasy RPG Music Pack/Event Music 3.ogg": "assets/audio/music/unlock.ogg",
        "PGS Fantasy RPG Music Pack/README.txt": "docs/licenses/JP-Soundworks-MUSIC-README.txt",
    },
    "magic-spells-sfx-lite-v21.zip": {
        "ogg/fire_cast_01.ogg": "assets/audio/sfx/fire_cast.ogg",
        "ogg/fire_impact_01.ogg": "assets/audio/sfx/fire_impact.ogg",
        "ogg/fizzle_01.ogg": "assets/audio/sfx/mana_empty.ogg",
        "ogg/heal_01.ogg": "assets/audio/sfx/heal.ogg",
        "ogg/ice_cast_01.ogg": "assets/audio/sfx/ice_cast.ogg",
        "ogg/ice_shatter_01.ogg": "assets/audio/sfx/ice_shatter.ogg",
        "ogg/arcane_blast_01.ogg": "assets/audio/sfx/arcane_cast.ogg",
        "ogg/void_impact_01.ogg": "assets/audio/sfx/arcane_impact.ogg",
        "ogg/zap_01.ogg": "assets/audio/sfx/lightning_cast.ogg",
        "ogg/thunder_01.ogg": "assets/audio/sfx/lightning_hit.ogg",
        "ogg/void_cast_01.ogg": "assets/audio/sfx/meteor_cast.ogg",
        "ogg/impact_01.ogg": "assets/audio/sfx/meteor_impact.ogg",
        "ogg/mana_01.ogg": "assets/audio/sfx/mana_use.ogg",
        "ogg/buff_01.ogg": "assets/audio/sfx/mana_pickup.ogg",
        "ogg/spell_ready_01.ogg": "assets/audio/sfx/potion_pickup.ogg",
        "ogg/ui/ui_grimoire_open_01.ogg": "assets/audio/sfx/chest_open.ogg",
        "ogg/ui/ui_magic_level_up_01.ogg": "assets/audio/sfx/victory.ogg",
        "LICENSE.txt": "docs/licenses/Willosuna-Magic-SFX-LICENSE.txt",
    },
    "RPG_Essentials_Free.zip": {
        "10_UI_Menu_SFX/001_Hover_01.wav": "assets/audio/sfx/menu_hover.wav",
        "10_UI_Menu_SFX/013_Confirm_03.wav": "assets/audio/sfx/menu_confirm.wav",
        "10_UI_Menu_SFX/033_Denied_03.wav": "assets/audio/sfx/menu_denied.wav",
        "10_UI_Menu_SFX/051_use_item_01.wav": "assets/audio/sfx/item_use.wav",
        "10_Battle_SFX/08_Bite_04.wav": "assets/audio/sfx/enemy_attack.wav",
        "10_Battle_SFX/15_Impact_flesh_02.wav": "assets/audio/sfx/enemy_hurt.wav",
        "10_Battle_SFX/69_Enemy_death_01.wav": "assets/audio/sfx/enemy_death.wav",
        "12_Player_Movement_SFX/08_Step_rock_02.wav": "assets/audio/sfx/step_stone.wav",
        "12_Player_Movement_SFX/61_Hit_03.wav": "assets/audio/sfx/player_hurt.wav",
        "8_Buffs_Heals_SFX/21_Debuff_01.wav": "assets/audio/sfx/defeat.wav",
        "10_Battle_SFX/22_Slash_04.wav": "assets/audio/sfx/goblin_attack.wav",
        "8_Buffs_Heals_SFX/17_Def_buff_01.wav": "assets/audio/sfx/goblin_hurt.wav",
        "10_UI_Menu_SFX/070_Equip_10.wav": "assets/audio/sfx/goblin_death.wav",
        "10_Battle_SFX/03_Claw_03.wav": "assets/audio/sfx/spider_attack.wav",
        "10_Battle_SFX/77_flesh_02.wav": "assets/audio/sfx/spider_hurt.wav",
        "8_Atk_Magic_SFX/46_Poison_01.wav": "assets/audio/sfx/spider_death.wav",
        "8_Atk_Magic_SFX/13_Ice_explosion_01.wav": "assets/audio/sfx/ghost_attack.wav",
        "8_Atk_Magic_SFX/25_Wind_01.wav": "assets/audio/sfx/ghost_hurt.wav",
        "8_Atk_Magic_SFX/22_Water_02.wav": "assets/audio/sfx/ghost_death.wav",
        "8_Atk_Magic_SFX/04_Fire_explosion_04_medium.wav": "assets/audio/sfx/jack_attack.wav",
        "8_Atk_Magic_SFX/30_Earth_02.wav": "assets/audio/sfx/jack_hurt.wav",
        "10_Battle_SFX/35_Miss_Evade_02.wav": "assets/audio/sfx/jack_death.wav",
        "8_Atk_Magic_SFX/18_Thunder_02.wav": "assets/audio/sfx/demon_attack.wav",
        "10_Battle_SFX/39_Block_03.wav": "assets/audio/sfx/demon_hurt.wav",
        "8_Buffs_Heals_SFX/30_Revive_03.wav": "assets/audio/sfx/demon_death.wav",
        "12_Player_Movement_SFX/56_Attack_03.wav": "assets/audio/sfx/minotaur_attack.wav",
        "8_Buffs_Heals_SFX/39_Absorb_04.wav": "assets/audio/sfx/minotaur_hurt.wav",
        "10_Battle_SFX/51_Flee_02.wav": "assets/audio/sfx/minotaur_death.wav",
        "10_Battle_SFX/55_Encounter_02.wav": "assets/audio/sfx/wave_spawn.wav",
        "8_Atk_Magic_SFX/45_Charge_05.wav": "assets/audio/sfx/boss_charge.wav",
    },
}

def main() -> None:
    total = 0
    destinations: set[str] = set()
    for archive_name, entries in SELECTED.items():
        with ZipFile(SOURCE / archive_name) as archive:
            missing = entries.keys() - set(archive.namelist())
            if missing:
                raise ValueError(f"Missing files in {archive_name}: {missing}")
            for original, relative_destination in entries.items():
                if relative_destination in destinations:
                    raise ValueError(f"Duplicate destination: {relative_destination}")
                destinations.add(relative_destination)
                destination = ROOT / relative_destination
                destination.parent.mkdir(parents=True, exist_ok=True)
                audio = archive.read(original)
                if not destination.exists() or destination.read_bytes() != audio:
                    destination.write_bytes(audio)
                print(f"{relative_destination}: {len(audio):,} bytes")
                total += 1
    print(f"Extracted/verified {total} selected assets from original music ZIPs.")


if __name__ == "__main__":
    main()
