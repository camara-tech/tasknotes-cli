{
  description = "A Nix flake for tasknotes-cli";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";  # Using nix unstable
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        nodejs = pkgs.nodejs_22;  # Using Node.js 22 LTS (Jod) - Current Active LTS
        
        # Create a package that includes only the production dependencies
        tasknotes-cli = pkgs.stdenv.mkDerivation {
          pname = "tasknotes-cli";
          version = "1.0.0";
          
          src = ./.;
          
          nativeBuildInputs = [
            nodejs
            pkgs.nodePackages.npm
          ];
          
          # Update node-fetch to a more recent version that's compatible with Node.js 20
          postPatch = ''
            ${pkgs.jq}/bin/jq '.dependencies."node-fetch" = "^3.3.2"' package.json > package.json.tmp
            mv package.json.tmp package.json
          '';

          buildPhase = ''
            export HOME=$TMPDIR
            npm ci --only=production --no-audit --no-fund --no-update-notifier
          '';

          installPhase = ''
            # Create necessary directories
            mkdir -p $out/bin $out/lib
            
            # Copy only the necessary files
            cp -r bin commands lib package.json package-lock.json $out/lib/
            
            # Create a wrapper script
            cat > $out/bin/tn <<EOF
            #!${pkgs.bash}/bin/bash
            export PATH=${nodejs}/bin:$PATH
            export NODE_PATH=$out/lib/node_modules
            exec ${nodejs}/bin/node $out/lib/bin/tn "$@"
            EOF
            
            chmod +x $out/bin/tn
          '';

          meta = with pkgs.lib; {
            description = "Command-line interface for TaskNotes with interactive mode and real-time NLP preview";
            homepage = "https://github.com/callumalpass/tasknotes-cli";
            license = licenses.mit;
            maintainers = [];
            platforms = platforms.all;
          };
        };
      in
      {
        packages = {
          default = tasknotes-cli;
          inherit tasknotes-cli;
        };

        # Development shell with all dependencies
        devShells.default = pkgs.mkShell {
          buildInputs = [
            nodejs
            pkgs.nodePackages.npm
            pkgs.nodePackages.typescript
            pkgs.nodePackages.typescript-language-server
          ];
          
          shellHook = ''
            echo "🚀 TaskNotes CLI development environment"
            echo "Available commands:"
            echo "  - 'npm install' - Install dependencies"
            echo "  - 'npm start'   - Run the CLI"
            echo "  - 'npm test'    - Run tests"
          '';
        };

        # For use with 'nix run'
        apps.default = flake-utils.lib.mkApp {
          drv = tasknotes-cli;
          exePath = "/bin/tn";
        };
        
        # For use with 'nix profile install'
        defaultPackage = tasknotes-cli;
      }
    );
}
