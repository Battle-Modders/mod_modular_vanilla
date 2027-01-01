// starting_scenario.MV_onWorldEntitySpawned must not receive entities which died right after spawning, because
// reading the tile of a dead world entity crashes the game

// Outside of the test because functions inside a generator can't read its locals
local function recordSpawned( _origin, _entities )
{
	_origin.MV_onWorldEntitySpawned = @( _entity ) _entities.push(_entity);
}

local function findFreeTile()
{
	local mapSize = ::World.getMapSize();
	for (local x = 10; x < mapSize.X - 10; x++)
	{
		for (local y = 10; y < mapSize.Y - 10; y++)
		{
			local tile = ::World.getTileSquare(x, y);
			if (!tile.IsOccupied && tile.Type == ::Const.World.TerrainType.Plains)
				return tile;
		}
	}
	::BBTest.fail("no free tile found");
}

::BBTest.add("MV_onWorldEntitySpawned: only called for living entities", function() {
	local origin = ::World.Assets.getOrigin();
	local original = origin.MV_onWorldEntitySpawned;
	local entities = [];
	recordSpawned(origin, entities);

	local script = "scripts/entity/world/attached_location/harbor_location";
	local dead = ::World.spawnLocation(script, findFreeTile().Coords);
	dead.die();
	local living = ::World.spawnLocation(script, findFreeTile().Coords);
	yield ::BBTest.waitMs(500);

	local foundDead = entities.find(dead) != null;
	local foundLiving = entities.find(living) != null;
	origin.MV_onWorldEntitySpawned = original;
	living.die();

	::BBTest.assert(foundLiving, "not called for the living entity");
	::BBTest.assert(!foundDead, "called for the dead entity");
}, { Phase = ::BBTest.Phase.World });
