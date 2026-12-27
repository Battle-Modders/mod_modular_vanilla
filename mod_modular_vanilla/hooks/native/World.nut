local function worldEntitySpawnedCallback( _entity )
{
	::World.Assets.getOrigin().MV_onWorldEntitySpawned(_entity);
}

// We schedule the event so that everything that happens to the entity directly after it is spawned is done
// before the event e.g. setting its faction, adding troops or calling `location.onSpawned` which adds named loot.
// This is also necessary because during New Campaign, world entities are spawned before the Origin is loaded.
// Using TimeUnit.Virtual here doesn't work during New Campaign when world is being
// generated, but works after that normally. TimeUnit.Real works in both situations - no idea why.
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
