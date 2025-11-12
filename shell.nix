{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  buildInputs = [
    pkgs.nodejs-20_x
    pkgs.nodePackages.npm
  ];
  
  shellHook = ''
    echo "TaskNotes CLI development environment"
    echo "Run 'npm install' to install dependencies"
    echo "Then you can run 'npm start' to start the CLI"
  '';
}
