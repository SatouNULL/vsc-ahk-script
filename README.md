# VSC-hide

This script is to make the desktop wallpaper the VS Code's background using [GlassIt-VSC](https://marketplace.visualstudio.com/items?itemName=s-nlf-fh.glassit) by minimising all other windows when I alt-tab back into VS Code.

The wallpapers are from [Wallpaper Engine](https://store.steampowered.com/app/431960/Wallpaper_Engine/).

![VSCode with the desktop wallpaper](readme-files/image.png)

## CallMode

When you are screen sharing, this script makes VS Code opaque and stops Wallpaper Engine so nobody sees the wallpaper. Everything goes back to normal a few seconds after the share ends.

It counts as screen sharing when:

- a Chromium browser (Chrome, Edge, Brave etc) shows its "is sharing your screen" bar
- a Firefox-based browser shows its sharing indicator
- Teams opens its compact meeting view (shown while sharing)
- Zoom shows its floating meeting toolbar(UNTESTED)

More apps can be added to `ShareWindows` in `CallMode.ahk` using the window title or class from AutoHotkey's Window Spy.

During a share, `glassit.alpha` is set to `255` in VS Code's `settings.json` and applied to the open VS Code windows. The previous value is restored afterwards.

Wallpaper Engine is paused with its `-control stop` command and resumed with `-control play`, so it doesn't show the crash / Safe Start prompt. If it isn't running, it's left alone.

The taskbar also switches to a fixed colour (`CallColour`, black by default) and goes back to whatever it was before when the share ends. If you shut down mid-call, the previous colour is written back first. Set `CallColour := ""` to leave the taskbar alone.

`dependencies/AccentColour.ahk` holds the code for reading and setting the taskbar colour. CallMode and TaskbarColour both use it, so keep the `dependencies` folder next to them.

## TaskbarColour

Wallpaper Engine can change the Windows accent colour (the taskbar colour) to match the wallpaper, but it leaves that colour behind when it is paused or closed. This script puts your own colour back whenever Wallpaper Engine is paused, stopped (including by CallMode) or closed. When it resumes, its colour comes back.

Wallpaper Engine counts as playing while its renderer processes are using CPU (`TB_IdleCpu`, 1% of one core by default). This works no matter what paused it. If a very still wallpaper gets treated as paused, lower `TB_IdleCpu`.

Your colour is kept in memory, taken whenever Wallpaper Engine isn't playing. If you change the accent colour while Wallpaper Engine is paused or closed, the new colour is used. Start the script before Wallpaper Engine (e.g. both at startup, script first) so it sees your real colour and not the wallpaper's. If you shut down or log off while Wallpaper Engine is playing, your colour is written back first, so the next boot starts with it.

During a CallMode call, TaskbarColour leaves the taskbar alone and lets CallMode handle it.

## Usage

Requires [AutoHotkey v2](https://www.autohotkey.com/). Run `Main.ahk` to start all the scripts, or run `VSC-hide.ahk` / `CallMode.ahk` / `TaskbarColour.ahk` on their own.
