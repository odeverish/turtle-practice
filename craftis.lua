-- chest_crafter.lua
-- Crafty Turtle: Crafts a wooden chest using logs from a chest in front

-- Crafting grid layout for turtle (slots 1-9, left-to-right, top-to-bottom):
-- 1 2 3
-- 4 5 6
-- 7 8 9

-- Chest recipe (8 planks in a ring, slot 5 empty):
-- P P P
-- P . P
-- P P P

local PLANK_SLOT    = 1   -- temp slot we'll pull planks into
local LOG_SLOTS     = {1} -- we'll use slot 1 to pull logs one at a time

local function clear_inventory()
  -- Drop everything except what we want to keep (clean slate)
  for i = 1, 16 do
    turtle.select(i)
    local info = turtle.getItemDetail()
    if info then
      turtle.dropDown() -- drop extras down
    end
  end
end

local function pull_logs(amount)
  -- Suck logs from the chest in front into slot 1
  turtle.select(1)
  local sucked = 0
  -- Open chest (just interact) and suck items
  -- We'll suck up to 'amount' logs
  for i = 1, amount do
    if turtle.suck(1) then
      sucked = sucked + 1
    else
      break
    end
  end
  return sucked
end

local function get_item_count(slot)
  turtle.select(slot)
  local info = turtle.getItemDetail()
  if info then return info.count else return 0 end
end

local function craft_planks()
  -- Place one log in slot 1, craft 4 planks
  -- Make sure slot 1 has exactly 1 log for one craft operation
  -- We craft in a 2x2: just put a log in slot 1
  turtle.select(1)
  local info = turtle.getItemDetail()
  if not info or not info.name:find("log") then
    print("No logs in slot 1!")
    return false
  end

  -- turtle.craft() uses whatever is in crafting grid (slots 1-9)
  -- For planks: just 1 log in slot 1 is enough (1x1 craft)
  -- But we need to be careful: only put 1 log at a time to get 4 planks
  -- Split one log out if we have more
  if info.count > 1 then
    -- Move extras to slot 2 temporarily
    turtle.transferTo(2, info.count - 1)
  end

  -- Craft planks from 1 log in slot 1
  if not turtle.craft() then
    print("Craft planks failed!")
    return false
  end

  -- Now we have planks in slot 1. Merge any extras back from slot 2
  if get_item_count(2) > 0 then
    turtle.select(2)
    turtle.transferTo(1) -- merge back (logs)
  end

  return true
end

local function setup_chest_recipe(plank_name)
  -- Clear all slots first
  for i = 1, 9 do
    turtle.select(i)
    local info = turtle.getItemDetail()
    if info then turtle.drop() end -- drop into chest below or forward
  end

  -- We need 8 planks spread across slots 1,2,3,4,6,7,8,9 (skip 5)
  -- Pull planks from wherever they are in inventory
  -- After crafting planks they'll be in slot 1, count = 4 per log (2 logs = 8 planks)
  local chest_slots = {1,2,3,4,6,7,8,9}
  local plank_slot_src = 1 -- planks are in slot 1 after crafting

  for _, dst in ipairs(chest_slots) do
    turtle.select(plank_slot_src)
    local info = turtle.getItemDetail()
    if not info or info.count < 1 then
      -- Look for more planks in other slots
      for s = 1, 16 do
        turtle.select(s)
        local si = turtle.getItemDetail()
        if si and si.name == plank_name then
          plank_slot_src = s
          break
        end
      end
    end
    turtle.select(plank_slot_src)
    turtle.transferTo(dst, 1)
  end

  -- Make sure slot 5 is empty
  turtle.select(5)
  local mid = turtle.getItemDetail()
  if mid then
    turtle.drop()
  end
end

local function find_planks()
  for i = 1, 16 do
    turtle.select(i)
    local info = turtle.getItemDetail()
    if info and info.name:find("planks") then
      return i, info.name, info.count
    end
  end
  return nil
end

-- ============================================================
--  MAIN
-- ============================================================
print("=== Chest Crafter ===")
print("Make sure the chest in front has wood logs!")
print()

-- Step 1: Pull 2 logs (need 8 planks = 2 logs)
print("[1] Pulling 2 logs from front chest...")
local got = pull_logs(2)
if got < 2 then
  print("ERROR: Only got " .. got .. " log(s). Need 2. Aborting.")
  return
end
print("    Got " .. got .. " logs.")

-- Step 2: Craft planks from log 1
print("[2] Crafting planks (log 1)...")
if not craft_planks() then return end

-- Step 3: Move planks aside, craft planks from log 2
-- After first craft, slot 1 has 4 planks. Slot 2 might have 1 log.
-- Move log to slot 1, planks to slot 3
turtle.select(1)
local after = turtle.getItemDetail()
if after and after.name:find("planks") then
  turtle.transferTo(3, 4) -- stash 4 planks in slot 3
end

-- Bring the second log to slot 1
if get_item_count(2) > 0 then
  turtle.select(2)
  turtle.transferTo(1)
end

print("[3] Crafting planks (log 2)...")
if not craft_planks() then return end

-- Now slot 1 has 4 planks, slot 3 has 4 planks = 8 total
-- Merge into slot 3
turtle.select(1)
turtle.transferTo(3)

print("    Total planks: " .. get_item_count(3))

-- Step 4: Arrange 8 planks into chest recipe pattern
print("[4] Arranging planks in crafting grid...")

-- Move all planks to a known slot first
turtle.select(3)
local plank_info = turtle.getItemDetail()
if not plank_info then
  print("ERROR: Lost planks! Aborting.")
  return
end
local plank_name = plank_info.name
print("    Using: " .. plank_name)

-- Clear slots 1-9 (move anything else away)
for i = 1, 9 do
  turtle.select(i)
  local info = turtle.getItemDetail()
  if info and info.name ~= plank_name then
    turtle.transferTo(10) -- send non-plank items to slot 10+
  end
end

-- Consolidate all planks into slot 3
for i = 1, 9 do
  if i ~= 3 then
    turtle.select(i)
    local info = turtle.getItemDetail()
    if info and info.name == plank_name then
      turtle.transferTo(3)
    end
  end
end

-- Now place 1 plank into each chest recipe slot (skip slot 5)
local recipe_slots = {1, 2, 3, 4, 6, 7, 8, 9}
for _, s in ipairs(recipe_slots) do
  turtle.select(3)
  turtle.transferTo(s, 1)
end

-- Ensure slot 5 is empty
turtle.select(5)
local s5 = turtle.getItemDetail()
if s5 then
  turtle.transferTo(10)
end

-- Step 5: Craft the chest!
print("[5] Crafting chest...")
turtle.select(1)
if turtle.craft() then
  print()
  print("SUCCESS! Chest crafted!")
  turtle.select(1)
  local result = turtle.getItemDetail()
  if result then
    print("Result: " .. result.count .. "x " .. result.name)
  end
else
  print("ERROR: Craft failed. Check recipe layout.")
  print("Slot contents:")
  for i = 1, 9 do
    turtle.select(i)
    local info = turtle.getItemDetail()
    if info then
      print("  Slot " .. i .. ": " .. info.count .. "x " .. info.name)
    else
      print("  Slot " .. i .. ": (empty)")
    end
  end
end
