set shell := ["bash", "-euo", "pipefail", "-c"]

launcher_name := "pi-gui"
launcher_dir := env_var_or_default("HOME", "") + "/.local/bin"

default:
    just --list

prep:
    pnpm install

build:
    pnpm --filter @pi-gui/desktop build

test:
    pnpm typecheck
    pnpm --filter @pi-gui/desktop run test:e2e

package: build

install: prep build
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ "$(uname -s)" != "Linux" ]]; then
      echo "This justfile only supports Linux." >&2
      exit 1
    fi

    repo_root="$(pwd)"
    launcher_dir="{{launcher_dir}}"
    launcher_path="${launcher_dir}/{{launcher_name}}"
    electron_bin="${repo_root}/node_modules/electron/dist/electron"
    app_dir="${repo_root}/apps/desktop"
    app_entry="${app_dir}/out/main/main.js"

    if [[ ! -x "${electron_bin}" ]]; then
      echo "Electron binary not found: ${electron_bin}" >&2
      echo "Run 'just prep' first." >&2
      exit 1
    fi

    if [[ ! -f "${app_entry}" ]]; then
      echo "Built app entry not found: ${app_entry}" >&2
      echo "Run 'just build' first." >&2
      exit 1
    fi

    mkdir -p "${launcher_dir}"
    LAUNCHER_PATH="${launcher_path}" ELECTRON_BIN="${electron_bin}" APP_DIR="${app_dir}" python -c 'from pathlib import Path; import os; Path(os.environ["LAUNCHER_PATH"]).write_text("#!/usr/bin/env bash\nset -euo pipefail\nexec " + repr(os.environ["ELECTRON_BIN"]) + " " + repr(os.environ["APP_DIR"]) + " \"$@\"\n", encoding="utf-8")'
    chmod +x "${launcher_path}"
    echo "Installed ${launcher_path}"
