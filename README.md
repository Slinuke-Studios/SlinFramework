-- Credits too 'NightTime Development' for the ANTI-Cheat https://www.youtube.com/@NightTimeDevelopments

# SlinFramework with new placements
## Reason
  I saw on youtube how someone was putting their client stuff inside Replicated Storage instead of StarterPlayerScripts.
I thought this was smart and tried it out, turns out it works the exact same. I also like the architecture of the scripts.

## ANTI-Cheat (Not sponsered or anything just thought it was cool)
  It gives a little frame on the bottom left, saying who is cheating and how and gives points and all that.
The points are like a score of how good their cheating. The point amount can obviously be changed in ACConfig.
I thought it was cool because I never took the time to do the Anti-Cheat myself.
**None of it looks like AI-Slop**, he even gave a script that has cheating stuff in it to help you test the system yourself.

Anti-Cheat Video - https://www.youtube.com/watch?v=h_qd3W1n9s0

From a glance, I can tell he does his videos for developers that are learning and need a little help.
Yes, this is technically a Free Model and could have been tampered. This can easily be removed from the framework.
The Anti-Cheat isn't deep inside the scripts or anything. Just 3 files.

**If you are wanting to delete it from the framework, Look for the files below. (The directory to files are after the names.**

- AntiCheat.server.lua | server.Services.AntiCheatService
- ACConfig.lua | server.Services.AntiCheatService
- AntiCheatLog.client.lua | shared.UI

If you see any other Default_Data entered inside PlayerDataService, don't mind it.
It's leftover from my previous projects that most likely didn't get out to the public.

-Slinuke
