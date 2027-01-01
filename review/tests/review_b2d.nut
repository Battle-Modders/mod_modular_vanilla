// G5-3: a new campaign with the seed that spawns harbors which die at once (see review_b2c.nut), with Reforged's origin
// Old Swordmaster, whose MV_onWorldEntitySpawned calls getTile(). Needs Reforged. The run crashes if the finding is right.
// Nothing is patched: only the seed and the origin of the runner's campaign are set.

::BBTest.Config.CampaignSettings.seed = "RV6271";
if (::Hooks.hasMod("mod_reforged"))
	::BBTest.Config.CampaignSettings.origin = "scenario.rf_old_swordmaster";

::BBTest.add("G5-3 new campaign with the Old Swordmaster", function() {
	yield ::BBTest.waitMs(2000);
	::logInfo("[BBTEST] FACT G5-3: campaign started without a crash, origin " + ::World.Assets.getOrigin().getID() + ", seed " + ::World.Assets.getSeedString());
}, { Phase = ::BBTest.Phase.World });
