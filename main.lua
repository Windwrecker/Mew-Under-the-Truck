-- Mew Under the Truck v1.4
--
-- Before Mew is caught:
--   The Vermilion harbor sailor offers access to the truck.
--
-- After Mew is caught:
--   The sailor returns to his normal S.S. Anne behavior:
--   asks for the ticket, flashes it if owned, says a ticket is needed
--   otherwise, or reports that the ship has sailed.

return function(mod)
  local TextBox = require("src.render.TextBox")
  local BattleState = require("src.battle.BattleState")
  local Flags = require("src.script.Flags")

  local TRUCK_MAP = "MEW_TRUCK_PIER"
  local RETURN_TEXT = "TEXT_MEW_TRUCK_SAILOR"
  local encounterBusy = false

  mod.content.maps:register(TRUCK_MAP, {
    id = TRUCK_MAP,
    label = "VermilionDock",
    index = 1001,
    tileset = "SHIP_PORT",
    width = 14,
    height = 6,
    borderBlock = 15,
    blocks = {
      14,12,12,12,12,12,22,21,12,12,3,12,12,14,
      19,1,1,1,1,4,5,6,7,1,1,1,1,12,
      17,13,13,13,13,8,9,10,11,13,13,13,13,12,
      17,13,13,13,13,13,13,13,13,13,13,13,13,12,
      17,13,13,13,13,13,13,13,13,13,13,13,13,12,
      16,18,18,18,18,18,18,18,18,18,18,18,18,14,
    },
    connections = {},
    warps = {},
    signs = {},
    objects = {
      {
        index = 1,
        movement = "STAY",
        name = "MEW_TRUCK_RETURN_SAILOR",
        range = "UP",
        sprite = "SPRITE_SAILOR",
        text = RETURN_TEXT,
        x = 14,
        y = 3,
      },
    },
  })

  local function warp(ow, mapId, x, y, facing)
    ow:startWarpTo(mapId, x, y, facing)
  end

  local function showNormalTicketDialogue(game, ow, npc, done)
    if npc then npc:facePlayer(ow.player) end

    local t = game.data.text or {}
    local shipLeft = Flags.get(game.save, "EVENT_SS_ANNE_LEFT")
    local hasTicket = (game.save.inventory.S_S_TICKET or 0) > 0

    local text
    if shipLeft then
      text = t._VermilionCitySailor1ShipSetSailText
        or "The ship set sail."
    else
      local ask = t._VermilionCitySailor1DoYouHaveATicketText
        or "Welcome to S.S.\nANNE!\fExcuse me, do you\nhave a ticket?"

      if hasTicket then
        text = ask .. "\f"
          .. (t._VermilionCitySailor1FlashedTicketText
              or "{PLAYER} flashed\nthe S.S.TICKET!")
      else
        text = ask .. "\f"
          .. (t._VermilionCitySailor1YouNeedATicketText
              or "You need a ticket\nto get aboard.")
      end
    end

    game.stack:push(TextBox.new(game, text, done))
  end

  local function returnToVermilion(game, ow)
    game.stack:push(TextBox.new(game,
      "The sailor brings\nyou back to\nVERMILION CITY.",
      function()
        encounterBusy = false
        warp(ow, "VERMILION_CITY", 19, 29, "up")
      end))
  end

  local function startMewEncounter(game, ow)
    if encounterBusy then return true end
    encounterBusy = true

    if mod.save:get("mewCaught", false) then
      game.stack:push(TextBox.new(game,
        "There are tiny\npawprints beneath\nthe truck...",
        function() encounterBusy = false end))
      return true
    end

    game.stack:push(TextBox.new(game,
      "Something is moving\nunder the truck...",
      function()
        local battle = BattleState.newWild(game, "MEW", 25)
        battle.onFinish = function(result)
          if result == "caught" then
            mod.save:set("mewCaught", true)
            ow:afterBattle(result, battle)
            returnToVermilion(game, ow)
          else
            encounterBusy = false
            ow:afterBattle(result, battle)
          end
        end
        game.stack:push(battle)
      end))
    return true
  end

  mod.content.map_scripts:register("VERMILION_CITY", {
    priority = 200,
    talk = {
      TEXT_VERMILIONCITY_SAILOR1 = function(game, ow, npc, done)
        -- Once Mew has been caught, restore the sailor's original purpose.
        if mod.save:get("mewCaught", false) then
          showNormalTicketDialogue(game, ow, npc, done)
          return
        end

        if npc then npc:facePlayer(ow.player) end
        game.stack:push(TextBox.new(game,
          "There's an old\nmaintenance path\nto a strange truck.\nI'll take you there!",
          function()
            done()
            warp(ow, TRUCK_MAP, 16, 2, "up")
          end))
      end,
    },
  })

  mod.content.map_scripts:register(TRUCK_MAP, {
    priority = 200,

    onInteract = function(game, ow, fx, fy)
      local p = ow.player

      local facingTruck =
        p.facing == "up"
        and fx >= 13 and fx <= 19
        and fy >= 0 and fy <= 2

      local adjacentTruck =
        fx >= 12 and fx <= 20
        and fy >= 0 and fy <= 3
        and p.cellY <= 4

      if facingTruck or adjacentTruck then
        return startMewEncounter(game, ow)
      end
      return false
    end,

    talk = {
      [RETURN_TEXT] = function(game, ow, npc, done)
        if npc then npc:facePlayer(ow.player) end
        game.stack:push(TextBox.new(game,
          "Ready to head\nback to VERMILION?",
          function()
            done()
            warp(ow, "VERMILION_CITY", 19, 29, "up")
          end))
      end,
    },
  })

  mod.log:info("Mew Under the Truck v1.4 loaded")
end
