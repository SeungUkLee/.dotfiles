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
        racket_langserver = {
          mason = false,
          cmd = { "racket", "--lib", "racket-langserver" },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    -- function form extends LazyVim's list instead of replacing it
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "haskell" })
    end,
  },
}
