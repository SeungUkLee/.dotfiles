return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- HLS comes from the project's devShell (templates/haskell, or the shared
        -- ~/.dotfiles#haskell* via hs-use), never mason, so it matches the project's GHC.
        hls = {
          mason = false,
          cmd = { "haskell-language-server-wrapper", "--lsp" },
          -- No "cabal": HLS advertises capabilities (inlay hints, document highlight, ...)
          -- for every file, but most of its plugins only handle .hs, so .cabal buffers
          -- get "-32601: No plugins are available" errors.
          filetypes = { "haskell", "lhaskell" },
          settings = {
            haskell = {
              formattingProvider = "fourmolu",
            },
          },
        },
        -- racket-langserver is a raco package in the user scope, installed by
        -- rkt-setup in the ~/.dotfiles#racket devShell; `racket` comes from that shell.
        racket_langserver = {
          mason = false,
          cmd = { "racket", "--lib", "racket-langserver" },
          -- Not "scheme": .ss/.scm/.sls files are usually Chez/R6RS, which the Racket
          -- expander rejects (bogus "no #lang" diagnostics).
          filetypes = { "racket" },
        },
        -- ocamllsp comes from the ~/.dotfiles#ocaml devShell (or the repo's ./_opam
        -- switch after `ml-use --opam`), never mason: it must match the compiler.
        -- Cross-module info comes from dune's build: run `dune build` (or --watch) once.
        ocamllsp = {
          mason = false,
          -- lspconfig's list minus "reason" (not used). :LspOcamllspSwitchImplIntf
          -- jumps between .ml and .mli.
          filetypes = { "ocaml", "ocamlinterface", "ocamllex", "menhir", "dune" },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    -- function form extends LazyVim's list instead of replacing it
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "haskell", "racket", "scheme", "ocaml", "ocaml_interface", "ocamllex", "menhir" })
    end,
  },
}
