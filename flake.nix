{
	description = "Allow making direnv devShells for Fish projects";

	inputs = {
		flake-parts = {
			type = "github";
			owner = "hercules-ci";
			repo = "flake-parts";
		};
		treefmt-nix = {
			type = "github";
			owner = "numtide";
			repo = "treefmt-nix";
			inputs.nixpkgs.follows = "nixpkgs";
		};
		nixpkgs = {
			type = "github";
			owner = "NixOS";
			repo = "nixpkgs";
			ref = "nixos-unstable";
		};
	};

	outputs = inputs @ {flake-parts, ...}:
		flake-parts.lib.mkFlake {inherit inputs;} {
			systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin"];
			imports = [
				inputs.treefmt-nix.flakeModule
				flake-parts.flakeModules.easyOverlay
			];
			perSystem = {
				config,
				self',
				pkgs,
				system,
				lib,
				...
			}: {
				treefmt.config = {
					projectRootFile = "flake.nix";
					programs =
						lib.attrsets.genAttrs
						[
							# Nix
							"alejandra" # formatting
							"statix" # lint
							"deadnix" # deadcode
							"flake-edit" # autofollow
							# Fish
							"fish_indent"
						]
						(_formatter: {enable = true;});
				};
				overlayAttrs.fish-nixenv = config.packages.default;
				packages = let
					pkgName = "fish-nixenv";
				in {
					default = self'.packages.${pkgName};
					${pkgName} =
						pkgs.stdenvNoCC.mkDerivation {
							name = pkgName;
							inherit system;
							src = ./.;
							installPhase =
								pkgs.writers.writeFish "install_fish-nixenv" ''
                  							function install-components --description='Install a component of the program'
                  								set --local -- source_dir ${./.}/{$argv[1]}
                  								set --local -- vendor_dir {$argv[2]}
                  								for source in {$source_dir}/**.fish
                  									set --local -- filename (
                  										string split --fields=2 --max=1 -- {$source_dir}/ {$source} |
                  										string replace --all -- / _
                  									)
                  									test {$vendor_dir} = functions && set --local -- filename _{$filename}
                  									install -D --mode=644 -- {$source} {$out}/share/fish/vendor_{$vendor_dir}.d/{$filename}
                  								end
                  							end

                  							install-components functions{,}
                  							install-components conf{.d,}
                '';

							meta =
								lib.fixedPoints.fix (self: {
									description = "Add Fish plugin development support to Direnv";
									longDescription = ''
                                        Fish plugin to create Nix development environments for Fish projects with Direnv compatibility.

                                        It makes Fish functions, completions, and shell initialization scripts from the Nix development environment available in the current Fish session.
                                    '';
									branch = "main";
									homepage = "https://github.com/Drazape/fish-nixenv";
									changelog = self.homepage + "/releases";
									license = lib.licenses.mit;
									sourceProvenance = [lib.sourceTypes.fromSource];
									platforms = lib.platforms.linux;
								});
						};
				};
			};
		};
}
