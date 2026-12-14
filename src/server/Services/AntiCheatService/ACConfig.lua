-- ModuleScript named "Config", parented INSIDE the AntiCheat Script
local Config = {}

--// GENERAL
Config.Mode = "Kick"             -- "LogOnly" = only log flags | "Kick" = kick when score hits StrikeLimit
Config.KickMessage = "Kicked by anti-cheat: suspicious activity detected."
Config.StrikeLimit = 10             -- score needed to kick
Config.ScoreDecayPerSecond = 0.25   -- score forgiven per second (protects against false flags)
Config.CheckInterval = 0.25         -- seconds between checks
Config.FlagCooldown = 1             -- seconds before the same check can flag the same player again
Config.PrintFlags = true            -- print flags to the Output window
--// GRACE PERIODS (checks pause for this many seconds)
Config.SpawnGrace = 3
Config.TeleportGrace = 2            -- after a teleport is flagged (stops flag cascades)
Config.SeatExitGrace = 2            -- after leaving a seat / vehicle / plane
Config.ExemptWhileSeated = true     -- players in a Seat or VehicleSeat are never flagged for movement

--// EXEMPT PLAYERS (mods / owners) - ALL checks skip these players
Config.Exempt = {
        UserIds = {
            8163464631
        },
        PlaceOwner = false,              -- auto-exempt the game owner (user, or group owner)
        Groups = {
                -- { GroupId = 1234567, MinRank = 200 },   -- everyone in this group at rank 200+
        },
}
Config.IgnoreExemptInStudio = true  -- in Studio the exempt list is ignored so you can test on your own account
--// FLAG LOG (on-screen list for testing)
Config.Viewers = {
        8163464631,                    -- UserIds that can see the on-screen flag log (everyone can in Studio)
}

--// CHECKS - set Enabled = false for anything your game doesn't need
Config.Checks = {
        Speed = {
                Enabled = true,
                Threshold = 1.3,            -- allowed = WalkSpeed * Threshold ...
                BaseAllowed = 32,           -- ... or this, whichever is higher. Set to your SPRINT speed + margin
                Window = 1.0,               -- seconds of continuous grounded movement that get averaged
                Weight = 2,
        },
        Teleport = {
                Enabled = true,
                Distance = 80,              -- studs moved in one check = teleport
                Weight = 4,
        },
        Fly = {
                Enabled = true,             -- turn OFF for plane / jetpack / glider games (or use Exempt)
                FallSpeed = 20,             -- falling slower than this while airborne counts as hovering
                MaxHoverTime = 2.5,         -- seconds of hovering before a flag
                Weight = 3,
        },
        Noclip = {
                Enabled = true,             -- flags moving through solid walls
                Weight = 1,
                MaxNormalY = 0.5,
        },
        Jump = {
                Enabled = true,             -- turn OFF if your game has double jumps / jump pads
                Tolerance = 1.4,            -- allowed height = normal jump height * Tolerance + Margin
                Margin = 2,
                Weight = 2,
        },
        Fling = {
                Enabled = true,
                MaxSpin = 100,              -- rad/s of the player's own body
                SustainedTime = 1.5,        -- must be sustained, so players who got flung are not flagged
                Weight = 2,
        },
        ToolRate = {
                Enabled = true,             -- flags auto-clickers on Tool.Activated
                MaxPerSecond = 15,
                Weight = 2,
        },
        Health = {
                Enabled = true,             -- health above MaxHealth
                Weight = 3,
        },
}

--// HONEYPOTS - fake remotes with tempting names. Nothing legit should ever fire them.
Config.Honeypots = { "GiveMoney", "AddCoins", "GiveCash", "SetAdmin" }
Config.HoneypotWeight = 10          -- 10 = instant kick at the default StrikeLimit

return Config