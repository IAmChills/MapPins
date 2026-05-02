# Minimap Click Add Archive

This file records the first-pass approach that was removed from the live addon.

Status:
- archived, not active in `MapPins.lua`
- minimap pin display remains active
- direct `Ctrl`-click pin placement on the minimap is disabled for now

## What was attempted

The prototype hooked `Minimap:HookScript("OnMouseUp", ...)` and, on `Ctrl` + left click, tried to convert the minimap click into zone coordinates by:

1. reading cursor position in `UIParent` space
2. measuring click offset from `Minimap:GetCenter()`
3. normalizing against minimap width/height
4. rejecting clicks outside the visible minimap shape
5. converting normalized minimap offset into world-distance units using minimap zoom radius
6. compensating for rotating minimap via `GetPlayerFacing()`
7. offsetting from `HBD:GetPlayerWorldPosition()`
8. converting back to zone coordinates with `HBD:GetZoneCoordinatesFromWorldInstance(...)`

## Removed helper names

These existed in `MapPins.lua` during the experiment:

- `MINIMAP_SIZE`
- `MINIMAP_SHAPES`
- `GetMinimapRadius()`
- `IsPointOnMinimapShape()`
- `GetMinimapClickZonePosition()`
- `addon:HandleModifiedMinimapClick()`
- `addon:InstallMinimapClickHandler()`

## Why it was removed

It worked, but placement was still slightly off and needed more calibration. Rather than keep a near-correct interaction in the addon, it was removed until we want to revisit it properly.

## Good starting points for a future retry

- `MapPins.lua`
  - reuse `addon:AddPin(mapID, x, y)`
  - keep current minimap display path as-is
- `libs/HereBeDragons/HereBeDragons-Pins-2.0.lua`
  - inspect minimap radius and placement math
  - especially the logic around:
    - `minimap_size`
    - minimap shape handling
    - rotation handling
    - `drawMinimapPin(...)`
- `libs/HereBeDragons/HereBeDragons-2.0.lua`
  - `GetPlayerWorldPosition()`
  - `GetPlayerZone()`
  - `GetZoneCoordinatesFromWorldInstance(...)`

## Suggested future implementation plan

If we re-enable this later, the safest path is:

1. restore the archived minimap click helpers
2. add a temporary debug print of:
   - click offset
   - computed world position
   - computed zone position
3. compare click placement with a few known landmarks near the player
4. calibrate orientation/offset per minimap rotation state
5. only then re-hook the minimap for `Ctrl`-click placement
