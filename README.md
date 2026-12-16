# ss-template

A Material 3 Expressive (M3E) theme and Nix flake wrapper for [ss](https://github.com/abap34/ss) slides (pinned to `v0.9.2`).

Compare [examples/ss-template/example.ss](examples/ss-template/example.ss) and [examples/vanilla/vanilla.ss](examples/vanilla/vanilla.ss) to see what the theme adds on top of plain `ss`.

## Using as a Nix Flake

Add `ss-template` to your deck repository's `flake.nix`:

```nix
{
  inputs.ss-template.url = "github:RheoTommy/ss-template";

  outputs = { ss-template, ... }: {
    devShells.x86_64-linux.default = ss-template.lib.mkSlideShell {
      system = "x86_64-linux";
      # Optional: generate custom M3 palettes usable as m3::brand.<variant>.<mode>
      seeds = {
        brand = "#0055AA";
      };
    };
  };
}
```

Entering the shell (`nix develop`):

- Puts `ss` on `PATH`, wrapped with a minimal TeX Live (`lualatex`, `luatexja`, `haranoaji`) for math and Japanese rendering.
- Symlinks `.ss-theme` beside every `ss.toml` (up to depth 4) so decks can `import "./.ss-theme/lib" as m3`.

You can also use `ss-template.lib.mkSlideEnv` to compose into your own shell, or run `ss-template.packages.<system>.default` directly.

## Quick Start

1. Create `ss.toml` and `slides.ss`:

   ```toml
   [project]
   entry = "slides.ss"
   asset_base_dir = "."
   ```

   ```ss
   import "./.ss-theme/lib" as m3

   document
     ;; Built-in seeds: terracotta | green | teal | blue | violet
     ;; Variants:       .neutral | .default | .expressive
     ;; Modes:          .light | .dark
     m3::setup_deck!(m3::terracotta.default.light)
     m3::decorate_code!()
   end

   page cover
     m3::cover!("Talk", "Hello, ss", "Your Name")
     m3::footer!("2026/01/01")
   end

   page sec1
     m3::section!("Introduction", "What this deck covers")
   end

   page body
     let h = m3::header!(m3::current_section(), "Overview")
     m3::place_body!(h, m3::text("Write **Markdown** and $f(x) = x^2$."))
   end
   ```

2. Enter the dev shell to link `.ss-theme`:

   ```bash
   nix develop
   ```

3. Render the deck:

   ```bash
   ss render --project . --output slides.pdf
   ```

## Design Principles

- **Stay close to standard `ss`.** Prefer built-in `ss` primitives and delete custom wrappers as upstream `ss` adds native support.
- **Generate palettes from seeds.** Compute every Material 3 role (`neutral` / `default` / `expressive`, `light` / `dark`) from seed colors with `@material/material-color-utilities`.
- **Keep decks reproducible.** Pin `ss` and bundle the required TeX Live packages in the flake so math and Japanese render identically across machines.

## Current Workarounds

Every custom implementation below exists because of a current limitation in `ss v0.9.2`. Each is intended to be replaced with standard `ss` once upstream supports it.

| Area | Why not standard `ss` | Current workaround |
| :--- | :--- | :--- |
| Document palette ([src/context.ss](src/context.ss)) | A document can register only a fixed-field `Theme`, not custom M3 roles. | Stores the `Palette` in a hidden placement on page 1 and reads it with `select`. |
| Math & inline math ([src/math.ss](src/math.ss)) | `ss` cannot theme math engine, ink color, or scale; TeX Live 2025 `pdflatex` also misplaces glyphs across multiple formulas and fails on Japanese. | Wraps `std:math::math` and `std:text::text` as `m3::math` / `m3::text` using `lualatex` and palette hex strings (`*_hex` in [src/palette.ss](src/palette.ss)). |
| Header title math ([src/layout.ss](src/layout.ss)) | Standard `Heading` accepts no `LatexConfig`. | Uses `heading_text` with `SemanticRole.heading` inside `m3::header!` and `m3::toc!`. |
| Table of contents ([src/layout.ss](src/layout.ss)) | Standard `toc` renders all entries into one `Text`, so the active section cannot be styled. | Places one row per level-1 `Heading` manually in `m3::toc!`. |
| Code blocks ([src/code.ss](src/code.ss)) | Standard `code` has no header band, line numbers, or per-line diff highlight colors, and `ss` has no loops or string splitting. | Uses a custom `CodeBlock` plus a document-level `m3::decorate_code!()` pass with a 32-line limit and a panel-colored stroke workaround for unpainted fence boxes. |
