::ModularVanilla.MH.hook("scripts/factions/actions/build_goblin_camp_action", function (q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/572682348339051498/
	// When building a goblin settlement, vanilla calls `getTileToSpawnLocation(tries, terrain, 20/25, 40/1000, 20, minY)`,
	// skipping two arguments. So `minY` (0.0, or 0.2 with the Blazing Deserts DLC) ends up as `_minDistToEnemyLocations`,
	// which lets goblin settlements spawn right next to locations of other factions and also ignores the intended `minY`.
	// Vanilla passes whole numbers for all distances, so a float there identifies this call. We move the value
	// back to `_minY` and use the default enemy distance (7), which every other kind of goblin camp uses.
	q.getTileToSpawnLocation = @(__original) { function getTileToSpawnLocation( _maxTries = 10, _notOnTerrain = [], _minDistToSettlements = 7, _maxDistToSettlements = 1000, _maxDistanceToAllies = 1000, _minDistToEnemyLocations = 7, _minDistToAlliedLocations = 7, _nearTile = null, _minY = 0.0, _maxY = 1.0 )
	{
		if (typeof _minDistToEnemyLocations == "float")
		{
			_minY = _minDistToEnemyLocations;
			_minDistToEnemyLocations = 7;
		}

		return __original(_maxTries, _notOnTerrain, _minDistToSettlements, _maxDistToSettlements, _maxDistanceToAllies, _minDistToEnemyLocations, _minDistToAlliedLocations, _nearTile, _minY, _maxY);
	}}.getTileToSpawnLocation;
});
