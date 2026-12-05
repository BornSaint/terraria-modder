# Old Man Spawn

Teleports the player next to the Old Man when entering a single-player world. Respawning after death still uses the normal world/bed spawn point.

If the Old Man is not present (for example, after Skeletron has been defeated), the mod falls back to the Dungeon entrance. If the world has no Dungeon, the mod does nothing and the player remains at the normal spawn point.

## Configuration

Open the Mod Menu with `F6` to configure:

| Setting | Default | Range | Description |
| --- | --- | --- | --- |
| Enabled | On | — | Enable or disable teleporting on world entry |
| DistanceTiles | 2 | 1–10 | Horizontal distance in tiles from the Old Man |

## Limitations

- Single-player only (`Main.netMode == 0`). In multiplayer, the mod does nothing.
