using System;
using Microsoft.Xna.Framework;
using Terraria;
using Terraria.ID;
using TerrariaModder.Core;
using TerrariaModder.Core.Config;
using TerrariaModder.Core.Events;
using TerrariaModder.Core.Logging;

namespace OldManSpawn
{
    public class OldManSpawnConfig : ModConfig
    {
        public override int Version => 1;

        [Client, Label("Enabled"), Description("Teleport next to the Old Man when entering a single-player world.")]
        public bool Enabled { get; set; } = true;

        [Client, Label("Distance (Tiles)"), Description("Horizontal distance in tiles from the Old Man."), Range(1, 10)]
        public int DistanceTiles { get; set; } = 2;
    }

    public class Mod : ModBase, IModLifecycle
    {
        private ILogger _log;
        private OldManSpawnConfig _config;
        private bool _pending;

        public override void Initialize(ModContext context)
        {
            _log = context.Logger;
            _config = context.GetConfig<OldManSpawnConfig>();

            GameEvents.OnWorldLoad += OnWorldLoadEvent;
            GameEvents.OnWorldUnload += OnWorldUnloadEvent;
            GameEvents.OnReturnToMenu += OnReturnToMenu;
            FrameEvents.OnPostUpdate += OnPostUpdate;

            _log.Info($"{Name} v{Version} initialized");
        }

        public void OnContentReady(ModContext context)
        {
        }

        public void OnConfigChanged()
        {
            _log?.Info($"Config changed: Enabled={_config.Enabled}, DistanceTiles={_config.DistanceTiles}");
        }

        public void OnWorldLoad()
        {
        }

        public void OnWorldUnload()
        {
        }

        public override void Unload()
        {
            GameEvents.OnWorldLoad -= OnWorldLoadEvent;
            GameEvents.OnWorldUnload -= OnWorldUnloadEvent;
            GameEvents.OnReturnToMenu -= OnReturnToMenu;
            FrameEvents.OnPostUpdate -= OnPostUpdate;
            _pending = false;
        }

        private void OnWorldLoadEvent()
        {
            _pending = true;
        }

        private void OnWorldUnloadEvent()
        {
            _pending = false;
        }

        private void OnReturnToMenu()
        {
            _pending = false;
        }

        private void OnPostUpdate()
        {
            if (!_pending) return;
            if (Main.gameMenu) return;

            if (Main.netMode != 0)
            {
                _pending = false;
                return;
            }

            if (Main.player == null || Main.myPlayer < 0 || Main.myPlayer >= Main.player.Length)
                return;

            Player player = Main.player[Main.myPlayer];
            if (player == null || !player.active)
                return;

            _pending = false;

            if (_config == null || !_config.Enabled)
                return;

            try
            {
                NPC oldMan = FindOldMan();
                if (oldMan != null)
                {
                    float targetX = oldMan.Center.X + _config.DistanceTiles * 16f - player.width / 2f;
                    float targetY = oldMan.Bottom.Y - player.height;
                    player.Teleport(new Vector2(targetX, targetY), 1, 0);
                    int tileX = (int)(targetX / 16f);
                    int tileY = (int)(targetY / 16f);
                    _log.Info($"Teleported next to Old Man at ({tileX}, {tileY})");
                    return;
                }

                if (Main.dungeonX > 0 && Main.dungeonY > 0)
                {
                    float targetX = Main.dungeonX * 16f + 8f - 10f;
                    float targetY = Main.dungeonY * 16f - 42f;
                    player.Teleport(new Vector2(targetX, targetY), 1, 0);
                    int tileX = (int)(targetX / 16f);
                    int tileY = (int)(targetY / 16f);
                    _log.Info($"Teleported to Dungeon entrance at ({tileX}, {tileY})");
                    return;
                }

                _log.Info("Old Man not found and Dungeon entrance unavailable; skipping teleport.");
            }
            catch (Exception ex)
            {
                _log.Error("Failed to teleport on world load", ex);
            }
        }

        private static NPC FindOldMan()
        {
            if (Main.npc == null) return null;

            for (int i = 0; i < Main.npc.Length; i++)
            {
                NPC npc = Main.npc[i];
                if (npc != null && npc.active && npc.type == NPCID.OldMan)
                    return npc;
            }

            return null;
        }
    }
}
