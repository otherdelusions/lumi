{
  programs.helix.languages = {
    language-server = {
      nib = {
        command = "nib";
        args = [ "lsp" ];
      };

      gopls.config = {
        gofumpt = true;
        staticcheck = true;
      };
    };

    language = [
      {
        name = "nix";
        language-servers = [ "nib" ];
        auto-format = true;
        formatter.command = "nixfmt";
        formatter.args = [ "-" ];
      }
      {
        name = "go";
        language-servers = [ "gopls" ];
        auto-format = true;
      }
      {
        name = "github-action";
        auto-format = true;
        formatter.command = "yamlfmt";
        formatter.args = [ "-" ];
      }
    ];
  };
}
