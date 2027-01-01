// G2-2: do Anatomists bros start a battle Confident after a save was loaded? Runs with and without MV, like review_facts.nut,
// but in a run of its own: it changes the origin of the campaign.

local function fact( _text )
{
	::logInfo("[BBTEST] FACT " + _text);
}

local function forbidden( _properties )
{
	return "MV_ForbiddenMoraleStates" in _properties ? "" + _properties.MV_ForbiddenMoraleStates.len() : "no MV";
}

::BBTest.add("facts anatomists morale after loading", function() {
	local oldID = ::World.Assets.getOrigin().getID();
	local origin = ::new("scripts/scenarios/world/anatomists_scenario");
	::World.Assets.m.Origin = origin;
	foreach (bro in ::World.getPlayerRoster().getAll())
	{
		if (!bro.getSkills().hasSkill("trait.determined"))
			bro.getSkills().add(::new("scripts/skills/traits/determined_trait"));
		bro.m.Mood = 6.9;
	}
	yield ::BBTest.saveAndReload();
	fact("origin after loading: " + ::World.Assets.getOrigin().getID());
	local bros = ::World.getPlayerRoster().getAll();
	::logInfo("[BBTEST] NOTE after loading: forbidden states of the first bro: base " + forbidden(bros[0].getBaseProperties()) + ", current " + forbidden(bros[0].getCurrentProperties()) + ", mood " + bros[0].getMoodState());
	local camps = ::BBTest.getEnemyCamps();
	::BBTest.assert(camps.len() != 0, "no enemy camp");
	yield ::BBTest.attackLocation(camps[0]);
	local confident = 0, all = 0;
	foreach (bro in ::BBTest.getPlayerBros())
	{
		all++;
		if (bro.getMoraleState() == ::Const.MoraleState.Confident)
			confident++;
	}
	fact("anatomists: confident bros at the start of the battle " + confident + " of " + all);
	yield ::BBTest.endCombat();
	::World.Assets.m.Origin = ::Const.ScenarioManager.getScenario(oldID);
}, { Phase = ::BBTest.Phase.World });
