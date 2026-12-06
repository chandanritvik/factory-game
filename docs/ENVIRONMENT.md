# Environment

Development environment used to build and test the game.

| Item | Value |
| --- | --- |
| OS | macOS (Apple silicon) |
| Engine | Godot 4.7.2 stable |
| Export templates | 4.7.2 |
| Renderer | Mobile |
| Language | GDScript |
| Java | Temurin 17 |
| Android SDK | platform-tools and build-tools |
| Tested on | Android phone, landscape |

## Notes

- Build and install commands are in [`BUILD.md`](BUILD.md).
- The adb server can restart between shell invocations; wait a moment and retry.
- If a screenshot is black, the screen is probably off or locked:
  `adb shell input keyevent 224` then `adb shell wm dismiss-keyguard`.
- `adb shell monkey ... 1` may inject one random event after launch. Force-stop
  and relaunch if that happens.
- macOS has no `timeout`; use Godot's `--quit-after <frames>` instead.
