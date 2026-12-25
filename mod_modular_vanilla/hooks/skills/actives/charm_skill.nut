::ModularVanilla.MH.hook("scripts/skills/actives/charm_skill", function(q) {
	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/685239996035115001/
	// Vanilla is missing an onVerifyTarget declaration in this skill, allowing Hexen to target invalid targets
	// e.g. those with MoraleState.Ignore.
	q.onVerifyTarget = @(__original) { function onVerifyTarget( _originTile, _targetTile )
	{
		return __original(_originTile, _targetTile) && _targetTile.IsOccupiedByActor && this.isViableTarget(this.getContainer().getActor(), _targetTile.getEntity());
	}}.onVerifyTarget;

	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/480360631586906381/
	// Some victims stay charmed when a Hexe who has charmed several characters dies.
	// Vanilla iterates over m.Slaves and removes the charmed effect from each victim, but the effect's onRemoved
	// calls removeSlave, which removes the victim from m.Slaves during the iteration, so the loop skips victims.
	// We free all victims by iterating over a clone, so the vanilla loop has nothing left to skip.
	q.onDeath = @(__original) { function onDeath( _fatalityType )
	{
		foreach (id in clone this.m.Slaves)
		{
			local e = ::Tactical.getEntityByID(id);
			if (e != null)
			{
				e.getSkills().removeByID("effects.charmed");
			}
		}

		__original(_fatalityType);
	}}.onDeath;
});
