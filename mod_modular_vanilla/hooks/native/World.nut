local function worldEntitySpawnedCallback( _entity )
{
	// The entity may have died since it was spawned e.g. vanilla kills a new harbor immediately when it can't be built.
	// Reading the tile of a dead world entity crashes the game.
	if (!_entity.isAlive())
		return;

	::World.Assets.getOrigin().MV_onWorldEntitySpawned(_entity);
}

// We schedule the event so that everything that happens to the entity directly after it is spawned is done
// before the event e.g. setting its faction, adding troops or calling `location.onSpawned` which adds named loot.
// This is also necessary because during New Campaign, world entities are spawned before the Origin is loaded.
// We use TimeUnit.Real because virtual time stands still while the world is paused, and New Campaign generates
// the world while paused. A TimeUnit.Virtual event would only fire once the player unpauses, and would be lost if
// the game is saved and loaded before that (vanilla calls ::Time.clearEvents() on load).
local function scheduleWorldEntitySpawned( _entity )
{
	::Time.scheduleEvent(::TimeUnit.Real, 1, worldEntitySpawnedCallback, _entity);
}

// MV: Changed
// Part of starting_scenario.MV_onWorldEntitySpawned event
local spawnEntity = ::World.spawnEntity;
::World.spawnEntity <- { function spawnEntity( ... )
{
	vargv.insert(0, this);
	local ret = spawnEntity.acall(vargv);
	scheduleWorldEntitySpawned(ret);
	return ret;
}}.spawnEntity;

// MV: Changed
// Part of starting_scenario.MV_onWorldEntitySpawned event
local spawnLocation = ::World.spawnLocation;
::World.spawnLocation <- { function spawnLocation( ... )
{
	vargv.insert(0, this);
	local ret = spawnLocation.acall(vargv);
	scheduleWorldEntitySpawned(ret);
	return ret;
}}.spawnLocation;
