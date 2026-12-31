::ModularVanilla.MH.hook("scripts/contracts/contracts/escort_caravan_contract", function (q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480361159011121150/
	// Vanilla measures the distances to the nearest goblin and orc camps from the nearest bandit camp.
	// We overwrite the function, because the distances are local variables. Only `goblins_dist` and `orcs_dist` differ from vanilla.
	q.spawnEnemies = @() { function spawnEnemies()
	{
		local tries = 0;
		local myTile = this.m.Destination.getTile();
		local tile;

		while (tries++ == 0)
		{
			local tile = this.getTileToSpawnLocation(myTile, 7, 11);

			if (tile.getDistanceTo(::World.State.getPlayer().getTile()) <= 6)
			{
				continue;
			}

			local nearest_bandits = ::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).getNearestSettlement(tile);
			local nearest_goblins = ::World.FactionManager.getFactionOfType(::Const.FactionType.Goblins).getNearestSettlement(tile);
			local nearest_orcs = ::World.FactionManager.getFactionOfType(::Const.FactionType.Orcs).getNearestSettlement(tile);
			local nearest_barbarians = ::World.FactionManager.getFactionOfType(::Const.FactionType.Barbarians) != null ? ::World.FactionManager.getFactionOfType(::Const.FactionType.Barbarians).getNearestSettlement(tile) : null;
			local nearest_nomads = ::World.FactionManager.getFactionOfType(::Const.FactionType.OrientalBandits) != null ? ::World.FactionManager.getFactionOfType(::Const.FactionType.OrientalBandits).getNearestSettlement(tile) : null;

			if (nearest_bandits == null && nearest_goblins == null && nearest_orcs == null && nearest_barbarians == null && nearest_nomads == null)
			{
				::logInfo("no enemy base found");
				return false;
			}

			local bandits_dist = nearest_bandits != null ? nearest_bandits.getTile().getDistanceTo(tile) + ::Math.rand(0, 10) : 9000;
			// MV: Changed
			// The following 2 lines are fixed to use the correct distance instead of `nearest_bandits`.
			local goblins_dist = nearest_goblins != null ? nearest_goblins.getTile().getDistanceTo(tile) + ::Math.rand(0, 10) : 9000;
			local orcs_dist = nearest_orcs != null ? nearest_orcs.getTile().getDistanceTo(tile) + ::Math.rand(0, 10) : 9000;
			local barbarians_dist = nearest_barbarians != null ? nearest_barbarians.getTile().getDistanceTo(tile) + ::Math.rand(0, 10) : 9000;
			local nomads_dist = nearest_nomads != null ? nearest_nomads.getTile().getDistanceTo(tile) + ::Math.rand(0, 10) : 9000;
			local party;
			local origin;

			if (bandits_dist <= goblins_dist && bandits_dist <= orcs_dist && bandits_dist <= barbarians_dist && bandits_dist <= nomads_dist)
			{
				party = ::World.FactionManager.getFactionOfType(::Const.FactionType.Bandits).spawnEntity(tile, "Brigands", false, ::Const.World.Spawn.BanditRaiders, ::Math.rand(80, 100) * this.getDifficultyMult() * this.getScaledDifficultyMult());
				party.setDescription("A rough and tough band of brigands preying on the weak.");
				party.setFootprintType(::Const.World.FootprintsType.Brigands);
				party.getLoot().Money = ::Math.rand(50, 100);
				party.getLoot().ArmorParts = ::Math.rand(0, 10);
				party.getLoot().Medicine = ::Math.rand(0, 2);
				party.getLoot().Ammo = ::Math.rand(0, 20);
				local r = ::Math.rand(1, 6);

				if (r == 1)
				{
					party.addToInventory("supplies/bread_item");
				}
				else if (r == 2)
				{
					party.addToInventory("supplies/roots_and_berries_item");
				}
				else if (r == 3)
				{
					party.addToInventory("supplies/dried_fruits_item");
				}
				else if (r == 4)
				{
					party.addToInventory("supplies/ground_grains_item");
				}
				else if (r == 5)
				{
					party.addToInventory("supplies/pickled_mushrooms_item");
				}

				origin = nearest_bandits;
			}
			else if (goblins_dist <= bandits_dist && goblins_dist <= orcs_dist && goblins_dist <= barbarians_dist && goblins_dist <= nomads_dist)
			{
				party = ::World.FactionManager.getFactionOfType(::Const.FactionType.Goblins).spawnEntity(tile, "Goblin Raiders", false, ::Const.World.Spawn.GoblinRaiders, ::Math.rand(80, 100) * this.getDifficultyMult() * this.getScaledDifficultyMult());
				party.setDescription("A band of mischievous goblins, small but cunning and not to be underestimated.");
				party.setFootprintType(::Const.World.FootprintsType.Goblins);
				party.getLoot().ArmorParts = ::Math.rand(0, 10);
				party.getLoot().Medicine = ::Math.rand(0, 2);
				party.getLoot().Ammo = ::Math.rand(0, 30);
				local r = ::Math.rand(1, 4);

				if (r == 1)
				{
					party.addToInventory("supplies/strange_meat_item");
				}
				else if (r == 2)
				{
					party.addToInventory("supplies/roots_and_berries_item");
				}
				else if (r == 3)
				{
					party.addToInventory("supplies/pickled_mushrooms_item");
				}

				origin = nearest_goblins;
			}
			else if (barbarians_dist <= goblins_dist && barbarians_dist <= bandits_dist && barbarians_dist <= orcs_dist && barbarians_dist <= nomads_dist)
			{
				party = ::World.FactionManager.getFactionOfType(::Const.FactionType.Barbarians).spawnEntity(tile, "Barbarians", false, ::Const.World.Spawn.Barbarians, ::Math.rand(80, 100) * this.getDifficultyMult() * this.getScaledDifficultyMult());
				party.setDescription("A warband of barbarian tribals.");
				party.setFootprintType(::Const.World.FootprintsType.Barbarians);
				party.getLoot().Money = ::Math.rand(0, 50);
				party.getLoot().ArmorParts = ::Math.rand(0, 10);
				party.getLoot().Medicine = ::Math.rand(0, 5);
				party.getLoot().Ammo = ::Math.rand(0, 30);

				if (::Math.rand(1, 100) <= 50)
				{
					party.addToInventory("loot/bone_figurines_item");
				}

				if (::Math.rand(1, 100) <= 50)
				{
					party.addToInventory("loot/bead_necklace_item");
				}

				local r = ::Math.rand(2, 5);

				if (r == 2)
				{
					party.addToInventory("supplies/roots_and_berries_item");
				}
				else if (r == 3)
				{
					party.addToInventory("supplies/dried_fruits_item");
				}
				else if (r == 4)
				{
					party.addToInventory("supplies/ground_grains_item");
				}
				else if (r == 5)
				{
					party.addToInventory("supplies/pickled_mushrooms_item");
				}

				origin = nearest_barbarians;
			}
			else if (nomads_dist <= barbarians_dist && nomads_dist <= goblins_dist && nomads_dist <= bandits_dist && nomads_dist <= orcs_dist)
			{
				party = ::World.FactionManager.getFactionOfType(::Const.FactionType.OrientalBandits).spawnEntity(tile, "Nomads", false, ::Const.World.Spawn.NomadRaiders, ::Math.rand(80, 100) * this.getDifficultyMult() * this.getScaledDifficultyMult());
				party.setDescription("A band of desert raiders preying on anyone trying to cross the seas of sand.");
				party.setFootprintType(::Const.World.FootprintsType.Nomads);
				party.getLoot().Money = ::Math.rand(50, 200);
				party.getLoot().ArmorParts = ::Math.rand(0, 10);
				party.getLoot().Medicine = ::Math.rand(0, 2);
				party.getLoot().Ammo = ::Math.rand(0, 20);
				local r = ::Math.rand(1, 4);

				if (r == 1)
				{
					party.addToInventory("supplies/bread_item");
				}
				else if (r == 2)
				{
					party.addToInventory("supplies/dates_item");
				}
				else if (r == 3)
				{
					party.addToInventory("supplies/rice_item");
				}
				else if (r == 4)
				{
					party.addToInventory("supplies/dried_lamb_item");
				}

				origin = nearest_nomads;
			}
			else
			{
				party = ::World.FactionManager.getFactionOfType(::Const.FactionType.Orcs).spawnEntity(tile, "Orc Marauders", false, ::Const.World.Spawn.OrcRaiders, ::Math.rand(80, 100) * this.getDifficultyMult() * this.getScaledDifficultyMult());
				party.setDescription("A band of menacing orcs, greenskinned and towering any man.");
				party.setFootprintType(::Const.World.FootprintsType.Orcs);
				party.getLoot().ArmorParts = ::Math.rand(0, 25);
				party.getLoot().Ammo = ::Math.rand(0, 10);
				party.addToInventory("supplies/strange_meat_item");
				origin = nearest_orcs;
			}

			party.getSprite("banner").setBrush(origin.getBanner());
			party.setAttackableByAI(false);
			party.setAlwaysAttackPlayer(true);
			local c = party.getController();
			local intercept = ::new("scripts/ai/world/orders/intercept_order");
			intercept.setTarget(::World.State.getPlayer());
			c.addOrder(intercept);
			this.m.UnitsSpawned.push(party.getID());
			return true;
		}

		return false;
	}}.spawnEnemies;
});
