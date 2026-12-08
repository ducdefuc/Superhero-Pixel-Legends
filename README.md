# Superhero Pixel Legends

A Roblox game, written in Luau and synced into Studio with [Rojo](https://rojo.space).

The game design and build order are in [docs/PLAN.md](docs/PLAN.md).

## Tools

The tools are pinned in `rokit.toml` and installed with [Rokit](https://github.com/rojo-rbx/rokit):

| Tool | What it does |
| --- | --- |
| Rojo | Syncs the `src` folder into Roblox Studio |
| Wally | Package manager for Roblox libraries |
| wally-package-types | Adds types to Wally packages for the language server |
| Selene | Linter |
| StyLua | Formatter |

VS Code extensions (VS Code suggests them when you open the folder): Rojo, Luau Language Server, StyLua, Selene.

## First-time setup

```powershell
rokit install
```

```powershell
wally install
```

Then install the Rojo plugin in Studio, either from the Creator Store or with:

```powershell
rojo plugin install
```

## Daily workflow

1. Start the sync server:

   ```powershell
   rojo serve
   ```

2. Open your place in Roblox Studio, open the Rojo plugin and click **Connect**.
3. Edit files in `src`. Studio updates as you save.

## Project layout

| Folder | Ends up in Studio as |
| --- | --- |
| `src/ReplicatedStorage/Shared` | `ReplicatedStorage.Shared` (modules for server and client) |
| `src/ServerScriptService/Server` | `ServerScriptService.Server` (server entry point `init.server.luau`) |
| `src/StarterPlayer/StarterPlayerScripts/Client` | `StarterPlayer.StarterPlayerScripts.Client` (client entry point `init.client.luau`) |
| `src/ServerScriptService/Vendor` | `ServerScriptService.Vendor` (third-party modules copied in unchanged, such as ProfileStore; not linted or formatted) |
| `Packages/` (from Wally) | `ReplicatedStorage.Packages` |
| `ServerPackages/` (from Wally) | `ServerScriptService.ServerPackages` |

File names decide the script type: `*.server.luau` is a Script, `*.client.luau` is a LocalScript, `*.luau` is a ModuleScript. A folder with an `init.*.luau` becomes that script, with the other files as its children.

Things built in Studio (maps, UI in StarterGui, models in Workspace) are kept: Rojo only replaces what is in `src`. Save the place file in Studio as usual.

## Adding a package

Add a line to `wally.toml` under `[dependencies]` (or `[server-dependencies]`), then:

```powershell
wally install
```

```powershell
rojo sourcemap default.project.json -o sourcemap.json
```

```powershell
wally-package-types --sourcemap sourcemap.json Packages/
```

## Lint and format

```powershell
selene src
```

```powershell
stylua src
```

## Build a place file

```powershell
rojo build -o build/SuperheroPixelLegends.rbxl
```
