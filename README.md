# ss-template

Nix flake wrapper and template for [`abap34/ss`](https://github.com/abap34/ss) slide decks.

## What this provides

- **Pinned `ss` CLI (`v0.9.2`)**: Matches the Marketplace VS Code extension (`abap34.ss-language-support`).
- **Minimal TeX Live (`pdflatex`)**: Wrapped into `ss`'s `PATH` so math rendering works from VS Code LSP/WYSIWYG outside `nix develop`.
- **Automatic VS Code setup**: `nix develop` configures `.vscode/settings.json` (`ss.cli.path`, `files.associations`) and `.vscode/extensions.json`.

## Quick start

```sh
nix flake init -t github:RheoTommy/ss-template
nix develop
ss doctor
ss render --project . --output deck.pdf
```

## Subdirectories in an existing repo

Keep `flake.nix` at the Git root and place slide decks (`ss.toml`, `slide.ss`) in any subdirectory such as `slides/`. Open the Git root in VS Code; the extension finds the nearest `ss.toml` upward from the active `.ss` file.

Merge into an existing `devShell` with `lib.mkSlideEnv`:

```nix
let
  slides = ss-template.lib.mkSlideEnv { inherit system; };
in
pkgs.mkShell {
  packages = [ /* existing packages */ ] ++ slides.packages;
  shellHook = ''
    ${slides.shellHook}
  '';
}
```

Or expose a dedicated shell with `devShells.<system>.slides = ss-template.lib.mkSlideShell { inherit system; };`, then render with `ss render --project slides --output slides/deck.pdf`.

## Options

- Pass `withLatex = false` (or use `nix develop .#no-latex`) to omit TeX Live.
- Run `ss-install-vscode-ext` inside the shell to install the VS Code extension via CLI.
