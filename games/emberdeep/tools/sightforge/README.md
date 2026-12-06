# Emberdeep sprites from SightForge

SightForge Studio is the studio's own sprite maker on the studio PC (internal name Claude Eyes Studio,
`%LOCALAPPDATA%\ClaudeEyesStudio`). Its pixel maker draws with Stable Diffusion XL base 1.0 plus the
`pixel-art-xl` LoRA on the RTX 5080, then turns the picture into real pixel art with its own `pixelart.pixelize`
(edge-following cells, palette snap, sel-out outline).

The scripts live on the studio PC in `Documents\Emberdeep-SightForge\`:

| Script | What it does |
|---|---|
| `gen_emberdeep.py [subject ...]` | 4 seeds per subject (hero, rat, bat, skeleton, shade, warden), top-down front-view prompt, about 7 s a picture; writes `runs\<time>\` |
| `cut_figures.py <run>` | the model often draws several figures (or a front/side/back turnaround) in one picture; cuts each out and pixelizes it |
| `make_sprite.py <..._full.png> <name> <height> [colours] [--pal]` | one game sprite: background off, the model's grey ground shadow removed, biggest figure kept, pixelized (`--pal` snaps to the Emberdeep palette), printed as base64 |
| `sheets.py`, `peek.py` | review sheets and enlarged previews |

## In the game

- **The Gloam Warden** (`BOSS` in `src.html`): `warden_s33` from run `20261205_214124`, `make_sprite.py ... 64 --pal`.
  It is 46x64 with 21 colours, all from the game palette, and is drawn at native size (it replaced a 24 px sprite
  doubled with Scale2x). The emissive eye glow was moved onto the new visor. See `boss_before_after.png` and `boss_in_game.png`.

## What we learned

- Large sprites (44-64 px: bosses, portraits, item art) come out well after the cleanup.
- At Emberdeep's 10-20 px sizes the automatic conversion gets muddy; there the generated art is better used as a
  reference for hand-placed rows.
- Always remove the generated ground shadow (the game draws its own) and cut figures apart before pixelizing.
- Write "front view, top-down three-quarter rpg view" in the prompt; the LoRA leans to side views and sprite sheets.
