-- Racket (SICP, EOPL, PLT, macros). racket, raco and racket-langserver come from the
-- ~/.dotfiles#racket devShell (rkt-use / rkt-setup), so start nvim in that directory.
return {
  {
    -- REPL in the buffer: <localleader>ee eval form, <localleader>eb eval buffer,
    -- <localleader>lv log in a vertical split. Runs `racket` from PATH.
    -- Scheme buffers (.ss/.scm/.sls) talk to Chez Scheme (`scheme` in the devShell).
    "Olical/conjure",
    ft = { "racket", "scheme" },
    init = function()
      vim.g["conjure#filetype#racket"] = "conjure.client.racket.stdio"
      vim.g["conjure#filetype#scheme"] = "conjure.client.scheme.stdio"
      vim.g["conjure#client#scheme#stdio#command"] = "scheme"
      vim.g["conjure#client#scheme#stdio#prompt_pattern"] = "> $"
    end,
  },
  {
    -- In Lisp code ' and ` are quote/quasiquote, not string delimiters: a
    -- buffer-local insert mapping shadows mini.pairs' global one.
    "nvim-mini/mini.pairs",
    optional = true,
    init = function()
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "racket", "scheme" },
        callback = function(ev)
          for _, key in ipairs({ "'", "`" }) do
            vim.keymap.set("i", key, key, { buffer = ev.buf })
          end
        end,
      })
    end,
  },
}
