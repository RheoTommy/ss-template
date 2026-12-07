{
  description = "Nix flake wrapper and reusable template for ss slides (CLI, LaTeX, and VS Code integration)";

  inputs = {
    # Pin to a tagged release so the CLI/LSP protocol matches the Marketplace VS Code extension.
    ss.url = "github:abap34/ss/v0.9.2";
    nixpkgs.follows = "ss/nixpkgs";
  };

  outputs =
    {
      nixpkgs,
      ss,
      ...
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
          withLatex ? true,
          autoSetupVscode ? true,
          vscodeDir ? ".",
        }:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          rawSs = ss.packages.${system}.default;

          # Minimal TeX Live for ss math rendering (article + preview + amsmath/amssymb + graphics + xcolor).
          texPkg = pkgs.texliveSmall.withPackages (
            ps: with ps; [
              preview
              amsmath
              amsfonts
              graphics
              xcolor
            ]
          );

          # Wrap ss so VS Code LSP/WYSIWYG launched outside `nix develop` still finds pdflatex.
          ssPkg =
            if withLatex then
              pkgs.runCommand "ss-with-math-env"
                {
                  nativeBuildInputs = [ pkgs.makeWrapper ];
                  meta.mainProgram = "ss";
                }
                ''
                  mkdir -p "$out/bin"
                  makeWrapper "${rawSs}/bin/ss" "$out/bin/ss" \
                    --prefix PATH : "${pkgs.lib.makeBinPath [ texPkg ]}"
                ''
            else
              rawSs;

          # Configure workspace VS Code files:
          # - .vscode/settings.json: pin ss.cli.path to the wrapped Nix binary (avoiding Linux iproute2 `ss` collision)
          #   and associate *.ss with ss-slide.
          # - .vscode/extensions.json: ensure `abap34.ss-language-support` is listed in recommendations.
          setupVscode = pkgs.writeShellApplication {
            name = "ss-setup-vscode";
            runtimeInputs = [ pkgs.jq ];
            text = ''
              target_dir="''${1:-.}"
              mkdir -p "$target_dir/.vscode"
              ss_bin="${ssPkg}/bin/ss"
              settings_file="$target_dir/.vscode/settings.json"
              if [ -f "$settings_file" ]; then
                tmp="$(mktemp)"
                jq --arg bin "$ss_bin" '
                  .["ss.cli.path"] = $bin
                  | .["files.associations"] = ((.["files.associations"] // {}) + {"*.ss": "ss-slide"})
                ' "$settings_file" > "$tmp"
                mv "$tmp" "$settings_file"
              else
                jq -n --arg bin "$ss_bin" '{
                  "ss.cli.path": $bin,
                  "files.associations": { "*.ss": "ss-slide" }
                }' > "$settings_file"
              fi

              ext_file="$target_dir/.vscode/extensions.json"
              if [ -f "$ext_file" ]; then
                tmp="$(mktemp)"
                jq '
                  .recommendations = ((.recommendations // []) + ["abap34.ss-language-support"] | unique)
                ' "$ext_file" > "$tmp"
                mv "$tmp" "$ext_file"
              else
                jq -n '{
                  "recommendations": [
                    "abap34.ss-language-support"
                  ]
                }' > "$ext_file"
              fi

              echo "Updated $settings_file (ss.cli.path=$ss_bin) and $ext_file"
            '';
          };

          installExtension = pkgs.writeShellApplication {
            name = "ss-install-vscode-ext";
            text = ''
              if command -v code >/dev/null 2>&1; then
                code --install-extension abap34.ss-language-support
              else
                echo "VS Code CLI (code) not found on PATH; install 'abap34.ss-language-support' from the Extensions view." >&2
              fi
            '';
          };

          vscodeDirArg = pkgs.lib.escapeShellArg vscodeDir;

          packages =
            [
              ssPkg
              setupVscode
              installExtension
              pkgs.poppler-utils
            ]
            ++ pkgs.lib.optional withLatex texPkg;

          shellHook = ''
            export PATH="${ssPkg}/bin:$PATH"
            ${pkgs.lib.optionalString autoSetupVscode ''
              if [ -w ${vscodeDirArg} ] && { [ -f ${vscodeDirArg}/flake.nix ] || [ -f ${vscodeDirArg}/ss.toml ] || [ -d ${vscodeDirArg}/.git ]; }; then
                ss-setup-vscode ${vscodeDirArg} >/dev/null
              fi
            ''}
          '';
        in
        {
          inherit
            pkgs
            packages
            shellHook
            rawSs
            ssPkg
            texPkg
            setupVscode
            installExtension
            ;
          ss = ssPkg;
          tex = texPkg;
        };

      mkSlideShell =
        {
          system,
          extraPackages ? [ ],
          withLatex ? true,
          autoSetupVscode ? true,
          vscodeDir ? ".",
        }:
        let
          env = mkSlideEnv {
            inherit
              system
              withLatex
              autoSetupVscode
              vscodeDir
              ;
          };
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

      packages = forAllSystems (
        system:
        let
          env = mkSlideEnv { inherit system; };
        in
        {
          default = env.ssPkg;
          ss = env.ssPkg;
          ss-unwrapped = env.rawSs;
          tex = env.texPkg;
          setup-vscode = env.setupVscode;
          install-vscode-ext = env.installExtension;
        }
      );

      devShells = forAllSystems (system: {
        default = mkSlideShell { inherit system; };
        no-latex = mkSlideShell {
          inherit system;
          withLatex = false;
        };
      });

      templates = {
        default = {
          path = ./templates/default;
          description = "Minimal ss slide deck powered by ss-template";
        };
      };
    };
}
