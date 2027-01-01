# ForeverSuite plugin API v1

An extension is a separate WoW addon. Declare `## Dependencies: ForeverSuite`
in its TOC and request the API from the global addon object. A version
number refers to the interface contract, independently of release numbers.
Unsupported versions return `nil, "unsupported version"`. Keep using v1 until
your addon explicitly supports a different contract.

```lua
local suite = _G.ForeverSuite
local api = suite and suite.GetAPI and suite:GetAPI(1)
if not api then return end

api:On("ready", function()
    api:RegisterTool("Example.Readiness", "Check my setup",
        "Print my current profile and guild module status.", function()
            local state = api:State()
            print(state.profile, api:IsEnabled("Guild"))
        end)
end)

local unsubscribe = api:On("profile", function(name, reason)
    print("Selected", name, reason)
end)
-- Call unsubscribe() when the extension stops listening.
```

## Methods

| Method | Contract |
| --- | --- |
| `api:State()` | A new table with `ready`, `version`, `combat`, `profile` and `theme`. The latter two can be absent before startup. Theme identifies the base artwork. |
| `api:IsEnabled(moduleID)` | Boolean. Unknown names return false. IDs such as `Guild`, `LootFeed` and `QoL` are case sensitive. |
| `api:On(event, callback)` | Returns a function that cancels the subscription, or nil and a reason. Up to 100 subscriptions per event. Callbacks run synchronously in registration order. |
| `api:RegisterTool(id, title, description, callback)` | Adds a searchable, pinnable Tools shortcut for this session. Its callback runs on click outside combat. Up to 50 tools. Use a unique ID of 1–48 letters, digits, dots, underscores or hyphens. Plain title and description limits are 48 and 160 bytes. |
| `api:RegisterTheme(spec)` | Adds a validated copy to Community themes for this session. Duplicate name and author pairs are rejected. The catalog limit of 50 includes built-in palettes. |

Both registration methods return true on success or false and a reason.
Callbacks should finish promptly. An error is recorded in the bounded
runtime diagnostics list and does not prevent other callbacks from running.

## Events

| Name | Callback arguments | When |
| --- | --- | --- |
| `ready` | none | After initialization, or immediately for late subscribers. |
| `module` | module ID, enabled | After a module toggle through SetModuleEnabled. |
| `profile` | profile name, reason | After a successful profile load. The default reason is `manual`. Automatic switches use `automatic`. |
| `theme` | base artwork name, optional palette name | After a successful theme selection. Profile loads emit the profile event. |

## Add a palette

```lua
local ok, reason = api:RegisterTheme({
    name = "Winter Lake", author = "Example",
    base = "Die-Hard Minimalist",
    accent = "91DBFF", surface = "122236", border = "517A99",
})
```

Base artwork must be Celestial Titan, Void Forge, Emerald Dream or
Die-Hard Minimalist. Each color is a six-digit RGB hex string without a
hash sign. Choose a dark background and a bright accent. Names and public
author labels are limited to 32 bytes each. Extra fields are rejected.
Registration never installs a palette. Open `/fs themes` and choose **Install palette**.
The local library holds up to 40 saved palettes.

## Localisation

FS2 loads its English strings from [enUS.lua](../work/Overhaul/Interface/AddOns/ForeverSuite/Localization/enUS.lua)
and [Modules.lua](../work/Overhaul/Interface/AddOns/ForeverSuite/Localization/Modules.lua).
A bundled language pack can call `FS:RegisterLocale(tag, strings)` after
these files and before the modules load. Missing keys fall back to English.
Use `M_` keys for module copy and `OPTION_` keys for the display names of
saved options. Preserve formatting placeholders. Keep IDs, event names,
data from game APIs and profile formats stable across languages. Reload the
UI to rebuild static labels after changing a language pack.
