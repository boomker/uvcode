# Python provider

The Neovim Python provider uses this configuration repository's `.venv`, not the
Python interpreter on the GUI or shell's `PATH`. `lua/user/options.lua` resolves
the configuration directory and selects `.venv/bin/python` (or
`.venv/Scripts/python.exe` on Windows) before plugins load. An explicitly set
`g:python3_host_prog` still takes precedence. Project virtualenv selection for
Python language servers remains separate.

From the configuration repository, create the environment and install its
provider dependency:

```sh
uv venv --managed-python --python 3.14 .venv
uv pip install --python .venv/bin/python -r requirements-provider.txt
```

On Windows, use `.venv/Scripts/python.exe` for the second command. The environment
is ignored by Git; `requirements-provider.txt` records the package needed to
recreate it. If the environment is absent, Neovim falls back to its regular
provider detection. Restart Neovim after creating the environment, then run
`:checkhealth vim.provider`.

## Project virtualenvs

The virtualenv selector loads after startup, including when a GUI opens a project
directory before any Python file. `lua/user/python_env.lua` discovers a valid
`.venv` or `venv` in the nearest project and selects it automatically. Nested
Python files use the same project environment; discovery stops at another
project's boundary. No activation command or dependency installation is run.

BasedPyright receives that interpreter before initialization. New editor
subprocesses and terminals inherit its `VIRTUAL_ENV` and executable search path.
An existing terminal needs to be reopened to inherit a changed environment.
`<Leader>se` still selects another interpreter; saved/manual selections and
explicit deactivation take precedence, and inline uv scripts keep the selector's
own environment handling. The Neovim provider above remains independent.

When shell startup files rebuild `PATH`, they must keep `$VIRTUAL_ENV/bin` first.
The shared Zsh profile in the dotfiles repository does this so a new terminal's
`python3` continues to use the selected environment.

Regression check: `nvim --headless -u NONE -l tests/python_env_spec.lua`.
