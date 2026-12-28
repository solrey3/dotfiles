-- Do not interrupt typing with automatic completion suggestions. Completion
-- remains available on demand with Ctrl-Space.
return {
  {
    "saghen/blink.cmp",
    opts = {
      completion = {
        menu = { auto_show = false },
      },
    },
  },
}
