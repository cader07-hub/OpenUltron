# macOS Install

```bash
curl -fsSL https://codeWithNitish01.github.io/OpenUltron/install.sh | bash
```

Works on Intel and Apple Silicon. The installer auto-detects your CPU/GPU.

## Prerequisites

If you've never run `git` or `curl` on this Mac, macOS will prompt you to install the Xcode Command Line Tools the first time you run them. Accept the prompt; that gives you both.

If you'd rather pre-install:

```bash
xcode-select --install
```

## Apple Silicon notes

- The installer picks `mlx` as the recommended engine via the standard hardware-detect path, but the foreground default is still Ollama for compatibility. Switch later with `ultron init --force` and pick `mlx` if you've installed `mlx-lm`.
- Unified memory is reported as "VRAM" by the installer — that's intentional; on Apple Silicon, system RAM is what GPU-accelerated models can use.

## Open Ultron with the microphone key

macOS doesn't let an app replace Siri, but a key can open Ultron instead. From a source
checkout that already [runs the HUD](voice-assistant.md):

```bash
./scripts/macos/ultron-key.sh install
```

This makes `~/Applications/Ultron.app`, which starts Ultron if needed and listens at once,
and a rule for [Karabiner-Elements](https://karabiner-elements.pqrs.org) that gives it the
microphone key (F5). Enable it under **Complex Modifications > Add predefined rule**. The
key then no longer starts Dictation or Siri. Google Chrome is recommended: the open window
is reused.

Without Karabiner-Elements, open the app from the Dock or say "Hey Siri, open Ultron".
`./scripts/macos/ultron-key.sh uninstall` removes both.

## See also

- [Full installer reference](install.md)
