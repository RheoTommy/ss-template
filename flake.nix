{
  description = "Nix flake wrapper and M3E theme for ss slides";

  inputs = {
    # Pin to a tagged release so the CLI/LSP protocol matches the Marketplace VS Code extension.
    ss.url = "github:abap34/ss/v0.9.2";
    nixpkgs.follows = "ss/nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      ss,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      mkSlideEnv =
        {
          system,
          linkTheme ? true,
          # Seed colors of the using repository: { <name> = "#RRGGBB"; }.
          seeds ? { },
        }:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # Minimal TeX Live for ss math rendering (article + preview + amsmath/amssymb + graphics + xcolor).
          # The theme sets math with lualatex. preview crops a page to the formula under lualatex
          # only when luatex85 is installed; without it every formula is a whole sheet of paper.
          # luatexja and haranoaji set Japanese inside a formula.
          texPkg = pkgs.texliveSmall.withPackages (
            ps: with ps; [
              preview
              amsmath
              amsfonts
              graphics
              xcolor
              luatex85
              luatexja
              haranoaji
            ]
          );

          # ss runs pdflatex or lualatex from PATH. The wrapper adds TeX Live to the PATH of ss alone, so math
          # renders however ss is started: from the shell, by an editor, or with `nix run`.
          ssPkg =
            pkgs.runCommand "ss-with-math-env"
              {
                nativeBuildInputs = [ pkgs.makeWrapper ];
                meta.mainProgram = "ss";
              }
              ''
                mkdir -p "$out/bin"
                makeWrapper "${ss.packages.${system}.default}/bin/ss" "$out/bin/ss" \
                  --prefix PATH : "${pkgs.lib.makeBinPath [ texPkg ]}"
              '';

          # The theme as decks import it. The palettes of `seeds` are generated here, not in the
          # using repository, so that they always have the roles this version of the theme reads.
          # lib.ss re-exports a name only when it imports that name explicitly, so the copy of
          # lib.ss gets an import line that names the seeds: a deck then writes `m3::<seed>`.
          themeDir =
            if seeds == { } then
              "${self}/src"
            else
              pkgs.runCommand "ss-theme" { } ''
                cp -r ${./src} "$out"
                chmod -R u+w "$out"
                cp ${mkPalettes { inherit system seeds; }} "$out/seeds.ss"

                # When two imports of lib.ss select the same name, ss keeps one without an error.
                for name in ${pkgs.lib.escapeShellArgs (builtins.attrNames seeds)}; do
                  if grep -v '^ *;;' "$out/lib.ss" | grep -qE "(^|[^A-Za-z0-9_])$name([^A-Za-z0-9_!]|$)"; then
                    echo "seeds: the theme already defines \"$name\". Choose another name." >&2
                    exit 1
                  fi
                done
                {
                  echo 'import "./seeds" as { ${builtins.concatStringsSep ", " (builtins.attrNames seeds)} }'
                  cat ${./src/lib.ss}
                } > "$out/lib.ss"
              '';

          # ss imports a module by its path relative to the deck, so the theme must sit next to each
          # deck: link .ss-theme -> the theme beside every ss.toml below the flake root.
          linkThemeHook = ''
            if [ -f flake.nix ]; then
              ${pkgs.findutils}/bin/find . -maxdepth 4 \( -name '.?*' -o -name node_modules \) -prune \
                -o -name ss.toml -printf '%h\0' \
                | ${pkgs.findutils}/bin/xargs -0 -r -I{} ln -sfn "${themeDir}" "{}/.ss-theme"
            fi
          '';
        in
        {
          inherit pkgs ssPkg;
          packages = [ ssPkg ];
          shellHook = pkgs.lib.optionalString linkTheme linkThemeHook;
        };

      # The seeds of src/palettes.ss. A seed added here must also be named in src/lib.ss.
      builtinSeeds = {
        terracotta = "#B85032";
        green = "#2E7D32";
        teal = "#007F73";
        blue = "#315DA8";
        violet = "#7B4BA2";
      };

      # An ss module with one ColorFamily per seed: `seeds` maps a name to "#RRGGBB".
      mkPalettes =
        { system, seeds }:
        let
          pkgs = nixpkgs.legacyPackages.${system};

          # Workaround: 0.4.0, the latest release, has relative imports without ".js", which the
          # ESM loader of Node.js rejects. The cause is in the published package, so the
          # extension is added to the unpacked copy.
          mcu =
            pkgs.runCommand "material-color-utilities-0.4.0"
              {
                src = pkgs.fetchurl {
                  url = "https://registry.npmjs.org/@material/material-color-utilities/-/material-color-utilities-0.4.0.tgz";
                  hash = "sha512-dlq6VExJReb8dhjj3a/yTigr3ncNwoFmL5Iy2ENtbDX03EmNeOEdZ+vsaGrj7RTuO+mB7L58II4LCsl4NpM8uw==";
                };
              }
              ''
                mkdir "$out"
                tar -xzf "$src" -C "$out" --strip-components=1
                find "$out" -name '*.js' -exec \
                  sed -E -i "/from '\.[^']*\.js'/! s/from '(\.[^']*)'/from '\1.js'/" {} +
              '';
        in
        pkgs.runCommand "palettes.ss" { nativeBuildInputs = [ pkgs.nodejs ]; } ''
          mkdir -p node_modules/@material
          ln -s ${mcu} node_modules/@material/material-color-utilities
          cp ${./scripts/generate-palettes.mjs} generate-palettes.mjs
          node generate-palettes.mjs ${
            pkgs.lib.escapeShellArgs (pkgs.lib.mapAttrsToList (name: hex: "${name}=${hex}") seeds)
          } > "$out"
        '';

      mkSlideShell =
        {
          system,
          extraPackages ? [ ],
          linkTheme ? true,
          seeds ? { },
        }:
        let
          env = mkSlideEnv { inherit system linkTheme seeds; };
        in
        env.pkgs.mkShell {
          packages = env.packages ++ extraPackages;
          inherit (env) shellHook;
        };
    in
    {
      lib = {
        inherit mkSlideEnv mkSlideShell;
      };

      packages = forAllSystems (system: {
        default = (mkSlideEnv { inherit system; }).ssPkg;
        # src/palettes.ss as it is generated. The file is committed, because decks import the theme
        # from the source tree; `checks.palettes` fails when the two differ.
        palettes = mkPalettes {
          inherit system;
          seeds = builtinSeeds;
        };
      });

      checks = forAllSystems (system: {
        palettes = nixpkgs.legacyPackages.${system}.runCommand "palettes-up-to-date" { } ''
          diff ${self.packages.${system}.palettes} ${./src/palettes.ss}
          touch "$out"
        '';
      });

      devShells = forAllSystems (system: {
        # The decks of this repository reach the theme at ./src themselves, so nothing is linked.
        # poppler-utils provides pdftoppm for scripts/build-gallery.mjs.
        default = mkSlideShell {
          inherit system;
          linkTheme = false;
          extraPackages = [ nixpkgs.legacyPackages.${system}.poppler-utils ];
        };
      });
    };
}
