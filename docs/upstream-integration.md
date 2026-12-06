# Upstream configuration integration

This branch selectively integrates useful changes from `ayamir/nvimdots` rather
than merging its full history: `dev` and upstream have diverged, and the local
configuration has additional plugins, settings, and keymaps. The reference was
upstream `main` at `0ad76fdd` (2026-12-01), tested here with Neovim 0.12.7.

## Configuration model

- `lua/modules/` contains template defaults; `lua/user/` contains personal
  choices. List-valued settings in `user/settings.lua` now explicitly replace
  template lists, preventing disabled or duplicate LSP servers from leaking
  into the active configuration.
- Plugin specs can select a complete user setup using
  `require("modules.utils").plugin_config("ui.catppuccin")`. For existing
  `load_plugin` calls, a structured `user/configs/<category>/<plugin>.lua`
  override takes precedence over the older flat `user/configs/<plugin>.lua`
  override. Functions in the structured location are full setup callbacks;
  table values merge with template options. Legacy flat callback semantics are
  retained.
- Missing optional modules are ignored, but errors raised by an installed
  module are surfaced instead of silently falling back to defaults.

## Choices

- Retained user keymaps and their triggers. The former Glance mappings for
  references, definitions, and implementations now invoke the configured
  Telescope/fzf picker backend because Glance was no longer part of the active
  plugin set. At the reference upstream revision, Diffview remains configured;
  Glance has been removed. Upstream routes references and implementations through
  the picker helper, while its definition keys still use Lspsaga.
- Kept the personal Telescope/fzf, Neo-tree, Diffview, Blink/LuaSnip,
  multi-cursor, yank history, scratch, and UI configurations. Removed duplicated
  plugin specs that conflicted with the template's actual plugin loaders.
- Replaced archived `stevearc/dressing.nvim` (last upstream commit
  2025-02-12) with the maintained Snacks input UI. Snacks is used only for
  `vim.ui.input`; the existing picker backend remains user-selectable.
- Snacks is the only newly added plugin in this upstream integration.
  `folke/lazydev.nvim` was added during the preceding health-check fixes and is
  now also used as a native Blink completion source. Removed the unused
  `blink.compat` adapter because the configured sources do not need it.
- Removed `neoconf.nvim`: its checked upstream revision still depends on legacy
  `nvim-lspconfig` setup hooks, while this configuration uses Neovim's native
  `vim.lsp.config` / `vim.lsp.enable` APIs. The health check's legacy server
  discovery was therefore not a reliable signal that the configured servers
  were unavailable.
- Removed `lsp_signature.nvim` because Blink already provides the configured
  signature window. Kept Diffview despite its older release activity because
  the local configuration relies on its extensive merge, history, layout, and
  keymap behavior; age alone was not treated as a reason to discard it.
- Preserved automatic directory changes for ordinary files while skipping
  virtual buffers such as `diffview://null`, which previously caused a silent
  directory-change error when opening or closing Diffview.
- Adopted upstream's parser-aware Treesitter startup/build guards, nil-safe
  theme handling, modern LSP setup, and formatter API fixes. The Python
  formatter/server configuration now avoids starting competing formatters and
  preserves the personal YAML formatting block.
- YAML diagnostics use a Mason-managed `yamllint`, installed when none-ls first
  loads. The generator waits for that executable and keeps using the nearest
  project `.yamllint` configuration. Sources remain explicitly configured.
- C/C++ and YAML servers use the filetypes actually emitted by this configuration
  (`c`, `cpp`, `yaml`), including Doxygen comments, Compose, GitLab CI and Helm
  values files. Go template extensions have explicit filetype detection and
  matching gopls template settings.
- The Python provider can use the configuration repository's ignored `.venv`.
  See [Python provider setup](python-provider.md) for reproducible installation.

## Validation

`tests/config_spec.lua` covers override precedence, optional-module failures,
dependency-list replacement, and formatter selection/save behavior. Local
headless integration checks cover the configured LSP servers, JSONC parser
mapping, plugin UIs, and preservation of keymap lhs values.
