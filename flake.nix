{
  description = "A Nix flake for tasknotes-cli";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        nodejs = pkgs.nodejs_22;  # Using Node.js 22 LTS (Jod) - Current Active LTS
        
        # Create a package using buildNpmPackage
        tasknotes-cli = pkgs.buildNpmPackage {
          pname = "tasknotes-cli";
          version = "1.0.0";
          
          src = ./.;
          
          # Use the package-lock.json for reproducible builds
          npmDepsHash = "sha256-iFtwNuawpsjgORB9xeng4zvP6xi60wMj2vtxUsPHuQM=";
          
          # Add makeWrapper for wrapProgram
          nativeBuildInputs = [ pkgs.makeWrapper ];
          
          # The package.json already defines the binary
          dontNpmBuild = true;
          
          # Install the package
          installPhase = ''
            runHook preInstall
            
            # Create bin directory
            mkdir -p $out/bin
            
            # Copy the built package
            cp -r node_modules $out/
            cp -r bin commands lib package.json $out/
            
            # Copy the tn script and make it executable
            cp bin/tn $out/bin/tn
            chmod +x $out/bin/tn
            
            # Create a wrapper script for the tn binary
            wrapProgram $out/bin/tn \
              --set NODE_PATH "$out/node_modules" \
              --prefix PATH : ${nodejs}/bin
              
            runHook postInstall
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
          nativeBuildInputs = [
            nodejs
            pkgs.nodePackages.npm
            pkgs.makeWrapper
            pkgs.jq
          ];  
          
          shellHook = ''
            echo "🚀 TaskNotes CLI development environment"
            echo "Available commands:"
            echo "  - 'npm install' - Install dependencies"
            echo "  - 'npm start'   - Run the CLI"
            echo "  - 'npm test'    - Run tests"
            echo ""
            echo "Installing dependencies..."
            npm install
            echo ""
            echo "✅ Ready! Run 'tn' or 'npm start' to use the CLI"
            
            # Create a symlink for tn command
            mkdir -p $PWD/.nix-shell/bin
            ln -sf $PWD/bin/tn $PWD/.nix-shell/bin/tn
            export PATH=$PWD/.nix-shell/bin:$PATH
          '';
        };

        # For use with 'nix run' - will show setup instructions
        apps.default = flake-utils.lib.mkApp {
          drv = tasknotes-cli;
          exePath = "/bin/tn";
        };
        
        # For use with 'nix profile install'
        defaultPackage = tasknotes-cli;
      }
    );
}
