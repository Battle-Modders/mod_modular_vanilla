// G5-3 with Reforged: what Reforged's origin Old Swordmaster does with a harbor that dies right after it was spawned, as in
// vanilla's settlement.buildAttachedLocation when harbor_location.onBuild fails. The run crashes if the finding is right.
// The event of the origin isn't patched.

::BBTest.Config.CampaignSettings.origin = "scenario.rf_old_swordmaster";

local function freeTile()
{
	local size = ::World.getMapSize();
	for (local x = 10; x < size.X - 10; x++)
	{
		for (local y = 10; y < size.Y - 10; y++)
		{
			local t = ::World.getTileSquare(x, y);
			if (!t.IsOccupied && t.Type == ::Const.World.TerrainType.Plains)
				return t;
		}
	}
}

::BBTest.add("G5-3 a harbor that lives (control)", function() {
	local harbor = ::World.spawnLocation("scripts/entity/world/attached_location/harbor_location", freeTile().Coords);
	yield ::BBTest.waitMs(1000);
	::logInfo("[BBTEST] FACT G5-3: living harbor, no crash, origin " + ::World.Assets.getOrigin().getID());
	harbor.die();
	yield ::BBTest.waitMs(500);
}, { Phase = ::BBTest.Phase.World });

::BBTest.add("G5-3 a harbor that dies at once", function() {
	local harbor = ::World.spawnLocation("scripts/entity/world/attached_location/harbor_location", freeTile().Coords);
	harbor.die();
	::logInfo("[BBTEST] FACT G5-3: harbor spawned and dead, waiting for the event");
	yield ::BBTest.waitMs(1000);
	::logInfo("[BBTEST] FACT G5-3: no crash");
}, { Phase = ::BBTest.Phase.World });
