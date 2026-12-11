::ModularVanilla.MH.hook("scripts/skills/actives/assault_skill", function(q) {
	// Convert the vanilla method of "setting" certain fields to instead be incremental changes
	q.onAfterUpdate = @() { function onAfterUpdate( _properties )
	{
		if (_properties.IsSpecializedInPolearms)
		{
			this.m.FatigueCostMult *= ::Const.Combat.WeaponSpecFatigueMult;
			if (this.getBaseValue("ActionPointCost") > 5)
			{
				this.m.ActionPointCost -= 1;
			}
		}
	}}.onAfterUpdate;

	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/570431182094876559/
	// Vanilla sets the name to "Impale" after every use. We reset it. This is relevant
	// when no second attack was performed. For resetting after the second attack, see
	// the hook on setImpaleInfo.
	q.onUse = @(__original) { function onUse( _user, _targetTile )
	{
		this.m.IsSecondAttack = false;
		local ret = __original(_user, _targetTile);
		this.resetField("Name");
		return ret;
	}}.onUse;

	// VanillaFix: https://steamcommunity.com/app/365360/discussions/1/570431182094876559/
	// Vanilla sets the name to "Impale" after every use. This function is called by a
	// scheduleEvent after the second attack. So we reset the name after the second attack.
	q.setImpaleInfo = @(__original) { function setImpaleInfo()
	{
		__original();
		if (this.m.IsSecondAttack)
		{
			this.resetField("Name");
		}
	}}.setImpaleInfo;
});
