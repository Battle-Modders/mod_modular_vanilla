::ModularVanilla.MH.hook("scripts/events/events/dlc4/cultist_origin_sacrifice_event", function (q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480361159011116925/
	// Vanilla removes the sacrificed brother without calling getSkills().onDeath, unlike in its other
	// events in which a brother dies, e.g. cultist_finale_event. So his skills can't react to his death.
	q.create = @(__original) { function create()
	{
		__original();

		foreach (screen in this.m.Screens)
		{
			if (screen.ID != "B")
				continue;

			local start = screen.start;
			screen.start = function( _event )
			{
				_event.m.Sacrifice.getSkills().onDeath(::Const.FatalityType.None);
				start(_event);
			}
		}
	}}.create;
});
