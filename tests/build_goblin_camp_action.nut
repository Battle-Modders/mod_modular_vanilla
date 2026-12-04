// VanillaFix: goblin settlements passing minY as _minDistToEnemyLocations in build_goblin_camp_action

::BBTest.add("build_goblin_camp_action: float minY argument is moved to _minY", function() {
	local faction = ::World.FactionManager.getFactionOfType(::Const.FactionType.Goblins);
	::BBTest.assert(faction != null, "goblin faction not found");

	local action = ::new("scripts/factions/actions/build_goblin_camp_action");
	action.setFaction(faction);

	local minY = 0.5;
	local mapSize = ::World.getMapSize();

	// Same argument pattern as vanilla's goblin settlement branch, without settlement distance limits
	local tile = action.getTileToSpawnLocation(1000, [], 0, 1000, 1000, minY);
	::BBTest.assert(tile != null, "no tile found");
	::BBTest.assert(tile.SquareCoords.Y >= ::Math.max(3, mapSize.Y * minY), "the float argument should be used as _minY, got Y = " + tile.SquareCoords.Y);

	foreach (location in ::World.EntityManager.getLocations())
	{
		if (location.getFaction() != faction.getID())
			::BBTest.assert(tile.getDistanceTo(location.getTile()) >= 7, "tile is closer than 7 tiles to " + location.getName());
	}
}, { Phase = ::BBTest.Phase.World });
