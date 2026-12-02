let
  pins = import ./npins;
  pkgs = import pins.nixpkgs-unstable { };
  serve = pkgs.writeShellScriptBin "serve" ''exec zola serve --drafts "$@"'';
  tofu = pkgs.opentofu.withPlugins (p: [ p.cloudflare_cloudflare ]);
  deploy = pkgs.writeShellScriptBin "deploy" ''
    terranix terra.nix > config.tf.json
    tofu init -input=false
    exec tofu apply "$@"
  '';
in
pkgs.mkShellNoCC {
  packages = [ pkgs.zola serve pkgs.terranix tofu deploy ];
  shellHook = ''echo -e "There's a \033[92;5;1mserve\033[0m command for fast prototyping here"'';
}
